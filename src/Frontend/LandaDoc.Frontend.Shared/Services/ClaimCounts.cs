using LandaDoc.Frontend.Shared.Services.ApiClients;
using LandaDoc.Shared.DTOs;
using Microsoft.AspNetCore.Components.Authorization;

namespace LandaDoc.Frontend.Shared.Services;

// The insurance-claim numbers next to the menus (Doctor: Payments; Patient: My Appointments), read
// from Payment. They change when a claim is filed or answered, which always sends someone an
// in-app notification, so they're read again on every live notification; pages where the user
// answers a claim themselves call RefreshAsync; and every two minutes, in case the hub is down.
public class ClaimCounts : IDisposable
{
    private static readonly TimeSpan RefreshEvery = TimeSpan.FromMinutes(2);

    private readonly IPaymentApiClient payments;
    private readonly NotificationHubService hub;
    private readonly AuthenticationStateProvider authState;
    private readonly PeriodicTimer timer = new(RefreshEvery);
    private bool started;

    public InsuranceClaimCountsDto Current { get; private set; } = new(0, 0, 0);
    public event Action? Changed;

    public ClaimCounts(IPaymentApiClient payments, NotificationHubService hub, AuthenticationStateProvider authState)
    {
        this.payments = payments;
        this.hub = hub;
        this.authState = authState;
        hub.NotificationReceived += OnNotification;
        authState.AuthenticationStateChanged += OnAuthStateChanged;
    }

    public async Task StartAsync()
    {
        if (started) return;
        started = true;
        await RefreshAsync();
        _ = RefreshPeriodicallyAsync();
    }

    public async Task RefreshAsync()
    {
        var user = (await authState.GetAuthenticationStateAsync()).User;
        InsuranceClaimCountsDto counts;
        if (user.Identity?.IsAuthenticated != true || user.IsInRole("Admin"))
        {
            counts = new(0, 0, 0);
        }
        else
        {
            try
            {
                counts = await payments.GetClaimCountsAsync();
            }
            catch (Exception)
            {
                return;   // Payment may be asleep: keep the numbers shown and try again later
            }
        }
        if (counts == Current) return;
        Current = counts;
        Changed?.Invoke();
    }

    private async Task RefreshPeriodicallyAsync()
    {
        while (await timer.WaitForNextTickAsync())
            await RefreshAsync();
    }

    private void OnNotification(NotificationDto notification) => _ = RefreshAsync();

    private void OnAuthStateChanged(Task<AuthenticationState> state) => _ = RefreshAsync();

    public void Dispose()
    {
        hub.NotificationReceived -= OnNotification;
        authState.AuthenticationStateChanged -= OnAuthStateChanged;
        timer.Dispose();
    }
}
