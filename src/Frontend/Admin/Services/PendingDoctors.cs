using LandaDoc.Frontend.Shared.Services;
using LandaDoc.Frontend.Shared.Services.ApiClients;
using LandaDoc.Shared.DTOs;
using Microsoft.AspNetCore.Components.Authorization;

namespace LandaDoc.AdminApp.Services;

// The doctors waiting for approval, behind the bell at the top of every page. The list is read
// from Admin; the Notification hub says at once when a doctor registers, and a refresh every
// two minutes catches anyone the hub missed (Notification asleep or reconnecting).
public class PendingDoctors : IDisposable
{
    private static readonly TimeSpan RefreshEvery = TimeSpan.FromMinutes(2);

    private readonly IAdminApiClient admin;
    private readonly NotificationHubService hub;
    private readonly AuthenticationStateProvider authState;
    private readonly PeriodicTimer timer = new(RefreshEvery);
    private readonly SemaphoreSlim gate = new(1, 1);
    private bool started;
    private bool loadedOnce;   // the first list of a sign-in is what was already waiting: no ring for it

    public IReadOnlyList<PendingDoctorDto> Items { get; private set; } = [];
    public event Action? Changed;
    // Doctors who started waiting since the last look: the bell rings for them
    public event Action<IReadOnlyList<PendingDoctorDto>>? Arrived;

    public PendingDoctors(IAdminApiClient admin, NotificationHubService hub, AuthenticationStateProvider authState)
    {
        this.admin = admin;
        this.hub = hub;
        this.authState = authState;
        hub.DoctorAwaitingApproval += OnDoctorAwaitingApproval;
        authState.AuthenticationStateChanged += OnAuthStateChanged;
    }

    public async Task StartAsync()
    {
        if (started) return;
        started = true;
        await hub.InitializeAsync();
        await RefreshAsync();
        _ = RefreshPeriodicallyAsync();
    }

    public async Task RefreshAsync()
    {
        var user = (await authState.GetAuthenticationStateAsync()).User;
        if (!user.IsInRole("Admin"))
        {
            Clear();
            return;
        }

        // One look at a time, so the hub and the timer can't both ring for the same doctor
        await gate.WaitAsync();
        try
        {
            List<PendingDoctorDto> latest;
            try
            {
                latest = await admin.GetPendingDoctorsAsync();
            }
            catch (Exception)
            {
                return;   // Admin may be asleep; keep what's shown and try again later
            }

            var known = Items.Select(d => d.Id).ToHashSet();
            var arrived = loadedOnce ? latest.Where(d => !known.Contains(d.Id)).ToList() : [];
            Items = latest;
            loadedOnce = true;
            Changed?.Invoke();
            if (arrived.Count > 0) Arrived?.Invoke(arrived);
        }
        finally
        {
            gate.Release();
        }
    }

    private async Task RefreshPeriodicallyAsync()
    {
        while (await timer.WaitForNextTickAsync())
            await RefreshAsync();
    }

    private void OnDoctorAwaitingApproval(PendingDoctorDto doctor) => _ = RefreshAsync();

    // Signing out empties the bell; the next admin to sign in starts with a fresh list and no ring
    private void OnAuthStateChanged(Task<AuthenticationState> state)
    {
        loadedOnce = false;
        _ = RefreshAsync();
    }

    private void Clear()
    {
        loadedOnce = false;
        if (Items.Count == 0) return;
        Items = [];
        Changed?.Invoke();
    }

    public void Dispose()
    {
        hub.DoctorAwaitingApproval -= OnDoctorAwaitingApproval;
        authState.AuthenticationStateChanged -= OnAuthStateChanged;
        timer.Dispose();
    }
}
