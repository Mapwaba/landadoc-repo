# The web apps on landadoc.fr

The three web apps run as three Vercel projects. Besides their `landadoc-*.vercel.app` addresses, they answer on LandaDoc's own domain, `landadoc.fr`, one subdomain per app:

| App | Address | Vercel project |
|---|---|---|
| Patient | `www.landadoc.fr` (`landadoc.fr` redirects to it) | `landadoc-patient` |
| Doctor | `doctor.landadoc.fr` | `landadoc-doctor` |
| Admin | `admin.landadoc.fr` | `landadoc-admin` |

The domain is registered at OVH, and its DNS is managed there.

**Current state (December 2026):** OVH has blocked the domain, so LandaDoc runs without it for now. The web apps are used at their `vercel.app` addresses, and the backend answers on Railway's addresses (`landadoc-<service>.up.railway.app`), see [DEPLOY-RAILWAY-VERCEL.md](DEPLOY-RAILWAY-VERCEL.md). A new domain will be connected the same way as described below, and its section 4 explains the API addresses.

## Why subdomains and not paths

Paths such as `landadoc.fr/doctor` and `landadoc.fr/admin` would put all three apps on one origin, which means:

- **They'd share browser storage.** The apps keep the login under the same name, so logging into the admin app in a browser would overwrite the patient login in that same browser.
- **More moving parts.** Each app would need to be rebuilt to run under a sub-path, and a fourth Vercel project would have to proxy requests to the other three.

Subdomains avoid both. The [Docker setup](docker-compose.prod.yml) uses subdomains for the same reason.

## How it's set up

### Vercel

Each project has its address under **Settings → Domains**, connected to the **Production** environment:

- `landadoc-patient` has `landadoc.fr` and `www.landadoc.fr`, added together with "Include apex and www variants". Vercel made `www` the main address.
- `landadoc-doctor` has `doctor.landadoc.fr`.
- `landadoc-admin` has `admin.landadoc.fr`.

Vercel issues the HTTPS certificates itself.

### OVH DNS zone

In OVH, under **Domain names → landadoc.fr → DNS zone**, these records point the addresses at Vercel:

| Type | Subdomain | Target |
|---|---|---|
| A | `@` | `216.198.79.1` |
| CNAME | `www` | the `…vercel-dns-017.com.` value Vercel gave |
| CNAME | `doctor` | the value Vercel gave |
| CNAME | `admin` | the value Vercel gave |

OVH's default parking records were deleted when these were added: the `A` records for `@` and `www` pointing at `213.186.33.5`, and the TXT records `1|www.landadoc.fr` and `3|welcome`. The **Redirection** tab is empty. Leave the mail records alone: MX, `_autodiscover`, `ovhmo-…_domainkey`, SPF and `_dmarc` for OVH mail, and the `brevo…` records for Brevo.

In OVH's form, the root of the domain is written `@`, and CNAME targets end with a dot.

### Backend (CORS)

The services only answer browsers on addresses they know. The four `landadoc.fr` addresses are built into the code, in [FrontendOrigins.cs](src/LandaDoc.Shared/Security/FrontendOrigins.cs), so every service accepts them whatever its Railway variables say. `Cors__AllowedOrigins__*` on Railway adds more addresses on top, which currently means the `vercel.app` ones.

To add or change a website address, edit `FrontendOrigins.Live` and push to Medical-api-repo.

### Card payments

On the Railway **landadoc-payment** service, `Frontend__PatientBaseUrl` should be the Patient app's main address: `https://www.landadoc.fr` while the domain is in use, `https://landadoc-patient.vercel.app` without it. Stripe sends patients back to this address after they pay.

## Checking

- Open `https://landadoc.fr`, `https://doctor.landadoc.fr` and `https://admin.landadoc.fr`, and log in to each.
- Search for a doctor and open their profile. The calendar should show open times, which proves the API accepts the new address.
- Make one card payment in test mode and check that Stripe brings you back to `www.landadoc.fr`.

If an app loads but shows errors or empty pages, open the browser's developer tools (F12) → **Console**. A message mentioning **CORS** means the address is missing from `FrontendOrigins.Live`, or the service hasn't been redeployed since it was added.

## Good to know

- **Each address has its own login.** Each address has its own browser storage, so logins on `vercel.app` don't carry over.
- **Use the new addresses everywhere.** Use them in emails, posters and QR codes. The mobile apps' links to the websites are in [config.dart](src/Mobile/landadoc_common/lib/src/config.dart).
- **Retiring `vercel.app` (optional).** Remove `Cors__AllowedOrigins__0` to `__2` from each Railway service. Railway redeploys the service when you save. The `vercel.app` addresses keep loading, but they can no longer talk to the API.
- **API addresses.** The API addresses are used by [deploy/vercel/appsettings.Production.json](deploy/vercel/appsettings.Production.json), the mobile apps' [config.dart](src/Mobile/landadoc_common/lib/src/config.dart), the callback URL registered with Makuta and the Stripe webhook. With addresses on LandaDoc's own domain (`*.api.<domain>`), moving the backend to another host only means repointing DNS records; none of those need to change.
