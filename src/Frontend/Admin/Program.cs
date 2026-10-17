using LandaDoc.AdminApp;
using LandaDoc.AdminApp.Services;
using LandaDoc.Frontend.Shared;
using LandaDoc.Frontend.Shared.Services;
using Microsoft.AspNetCore.Components.Web;
using Microsoft.AspNetCore.Components.WebAssembly.Hosting;
using Microsoft.Extensions.DependencyInjection;

var builder = WebAssemblyHostBuilder.CreateDefault(args);
builder.RootComponents.Add<App>("#app");
builder.RootComponents.Add<HeadOutlet>("head::after");

builder.Services.AddLandaDocFrontendShared(builder.Configuration);
builder.Services.AddScoped<PendingDoctors>();

var host = builder.Build();
await host.Services.GetRequiredService<ILanguageService>().InitializeAsync();
await host.RunAsync();
