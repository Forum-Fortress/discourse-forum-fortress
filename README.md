# Forum Fortress – Anti-Spam for Discourse

**Powerful forum spam protection. Simple setup. Free forever.**

Stop forum spam without CAPTCHA. Forum Fortress helps protect Discourse registrations, public-category topics and replies, edits and supported profile changes. Install the plugin, complete its initial connection and let it start checking supported submissions. No portal account or payment details are required.

Forum Fortress uses account history, behavioural and content analysis, link analysis and reputation intelligence to assess supported submissions, including previously unseen spam. That helps catch spammers who return to add promotional links after signup.

Checks take place between your forum server and our hosted service over HTTPS. Forum Fortress adds no CAPTCHA or tracking scripts to public forum pages. Private messages are excluded. Raw event data is subject to a five-day operational retention limit. Derived abuse-prevention signals and non-raw decision information may be retained; encrypted backups have separate rotation periods. See our [privacy policy](https://forumfortress.com/privacy/).

Eligible new forums receive a 30-day Pro trial without payment details. Continue on Forever Free ($0/year), or choose Core ($10/year) or Pro ($40/year). All plans use the same core spam detection engine, with different usage allowances and features. [Compare plans](https://forumfortress.com/pricing/).

Linking an email is recommended for access to the optional Forum Fortress portal, decision explanations, reporting incorrect decisions and Insights. Protection can begin without a portal account. The plugin works alongside native moderation and is free, open-source software licensed under GPL-2.0-or-later. The hosted service is separate.

Private messages and access-restricted categories are excluded.

## Installation

Self-hosted Discourse 2026.8.0 or later supported releases. Add the official GitHub repository to the after_code plugin hook of your self-hosted Docker installation, rebuild, then enable and connect Forum Fortress in the native admin dashboard. Follow the installation guide for the exact commands.

- [Latest release and download](https://forumfortress.com/platforms/discourse/)
- [Installation guide](https://forumfortress.com/docs/install/discourse/)
- [Interactive portal demo](https://forumfortress.com/portal-demo/)
- [Source and issue tracker](https://github.com/Forum-Fortress/discourse-forum-fortress)
- [Support](https://forumfortress.com/support/)
- [Service status](https://status.forumfortress.com/)

## Current coverage

- New account registration, including the identity data described below, before the `User` record is accepted.
- New topics and replies in categories without read restrictions, before `NewPostManager` creates the post.
- Reply edits and first-post body/title edits in categories without read restrictions, before the revision transaction commits.
- Username/name changes and the supported profile fields `bio_raw` and `website`; these checks include account identity data as well as the fields changed in that submission.
- A native Forum Fortress dashboard showing enablement, local configuration, protection coverage, failure mode, an explicit connection test, and admin-only portal login.

Private messages and content in access-restricted categories are not sent to Forum Fortress. For a category-and-content edit, the check is skipped if either the current category or intended destination is restricted. If the plugin cannot establish the effective category safely, it skips the external content check without rejecting the Discourse action. Category-only moves do not create a content check.

Here, “without read restrictions” describes the category’s Discourse access setting; it does not claim that anonymous visitors can read the content. An otherwise unrestricted category on a site with `login_required` enabled is still eligible for checks. Staff, system, bot, and staged-user activity is skipped deliberately. Discourse has no direct equivalent of the Flarum signature field, so signature checks are not claimed here.

## Requirements

- A current supported Discourse installation. The plugin declares its minimum supported Discourse version in `plugin.rb`.
- Outbound HTTPS access from the Discourse application to the Forum Fortress control and check endpoints.
- Anonymous setup is available through the initial connection. An existing site can instead use a short-lived bootstrap token issued by Forum Fortress.

## Installation

On a standard self-hosted Docker installation, add the public repository to the `hooks.after_code` section of `/var/discourse/containers/app.yml`:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/discourse/docker_manager.git
          - git clone https://github.com/Forum-Fortress/discourse-forum-fortress.git
```

Keep the existing `docker_manager` line and add only the Forum Fortress line beneath it. If the existing lines use `sudo -E -u discourse`, use the same prefix for this clone command. Then rebuild:

```sh
cd /var/discourse
./launcher rebuild app
```

This is Discourse's standard plugin installation method. Back up the site before rebuilding.

For a development checkout, clone this repository and symlink it into the
Discourse plugin directory:

```sh
cd /path/to
git clone https://github.com/Forum-Fortress/discourse-forum-fortress.git
ln -s /path/to/discourse-forum-fortress /path/to/discourse/plugins/discourse-forum-fortress
```

Restart a development instance or rebuild a production instance after adding or updating the plugin. Do not copy this plugin into Discourse core or patch core files.

## Uninstallation

Before removing the plugin directory, run its cleanup task inside the Discourse application container:

```sh
cd /var/discourse
./launcher enter app
cd /var/www/discourse
RAILS_ENV=production bundle exec rake forum_fortress:uninstall
exit
./launcher rebuild app
```

The task first asks Forum Fortress to deprovision the authenticated site, then removes all Forum Fortress site-setting overrides from every Discourse database. It treats an already removed site or an installation with no local identity as clean. If remote deprovisioning cannot be confirmed, it leaves the local identity in place so the task can be retried. To remove local settings despite a confirmed Forum Fortress outage, rerun with `FORUM_FORTRESS_FORCE_LOCAL_CLEANUP=1`, understanding that the remote site may then require manual removal.

After the task succeeds, remove the Forum Fortress `git clone` line from `containers/app.yml` and rebuild Discourse. Merely disabling the plugin is reversible and intentionally does not deprovision the Forum Fortress site.

## Configuration

After installation, open **Admin → Plugins → Forum Fortress → Dashboard**, or configure the `Forum Fortress` plugin settings directly.

1. Enable `forum_fortress_enabled`.
2. Leave `forum_fortress_api_key` blank for automatic bootstrap, or enter the key supplied by Forum Fortress. It is a server-only secret setting. If Forum Fortress already knows this domain and its existing key is unavailable, enter an issued short-lived token in `forum_fortress_bootstrap_token`; the plugin clears that token after bootstrap succeeds.
3. Select the API region. Keep global fallback disabled unless the site’s operating policy permits cross-region fallback.
4. Keep `forum_fortress_fail_open` enabled initially. Disable it only when the administrator explicitly wants a temporary Forum Fortress outage to reject registrations/posts.
5. Use **Test connection** to verify an authenticated heartbeat and site status response.
6. Use **Open Forum Fortress portal** for an admin-only, short-lived portal login. Discourse requests the launch URL server-side and only redirects to validated Forum Fortress HTTPS hosts.

The site ID and endpoint state are hidden server-side settings maintained by the plugin. The legacy preferred-endpoint setting is retained only for offline issuer pinning; normal requests always start at the selected GeoDNS hostname. No API key is serialized to browser settings or exposed to frontend JavaScript.

## Optional repeat-offender enforcement and cleanup

In **Discourse site settings > Plugins > Forum Fortress**, the **Repeat
offender action** defaults to **off**. Upgrading never automatically enables
cleanup; any previously selected ban-only mode is preserved.
Select **suspend** to retain the existing reversible seven-day Discourse
suspension, or select **suspend_and_clean** to also remove eligible existing
public replies authored by that member. Both options remain opt-in and use
separate service-certified eligibility gates.

The service exposes optional boolean eligibility advisories without scoring
internals or local forum user IDs. **suspend** retains the existing threshold:
two independent `escalation_eligible: true` blocks in 24 hours and at most ten
posts. **suspend_and_clean** requires three independent
`repeat_cleanup_eligible: true` blocks in 24 hours (original score at least 80)
and at most five actual forum posts, counting topic starters and regular
replies in public and restricted categories. Private messages and whispers are
excluded from that count. Cleanup evidence uses its own event set, so switching
modes cannot reuse earlier ban-only events. Older services, policy-only blocks,
failures, registrations and guests cannot trigger the action. A native job
rechecks local settings, staff/system exemptions, member age, and post count.
A successful suspension and cleanup have separate durable receipts, so failed
cleanup can retry without applying the ban again. A moderator reversal prevents
stale work from re-banning or re-cleaning the member. Existing moderator
suspensions take precedence. Cleanup requires the same native suspension
timestamps and expiry, acting user and staff-history record captured in the
Forum Fortress receipt. A moderator replacement stops cleanup; older receipts
without this identity cannot authorize cleanup of an existing suspension.
Suspension and its receipt, and each native
deletion and its receipt, are committed together in database transactions.
There are no extra API
calls or changes to signup, normal checks or existing credentials.

Cleanup calls Discourse's native `PostDestroyer`, which soft-deletes posts and
records staff moderation history; moderators can restore them through the
normal Discourse interface. It processes only regular public replies written
by the offender, in a bounded batch of at most five. It excludes topic first
posts, private messages, whispers, access-restricted categories, profile fields
and content authored by anyone else. Skipping first posts prevents a reply cleanup from removing an
entire discussion that includes legitimate members. Permanent account or
content deletion is not part of this feature.

## API and failure behaviour

The plugin uses the established Forum Fortress contract: `/v1/site/bootstrap`, the `register`, `topic`, `reply`, `topic_edit`, `reply_edit`, and `profile_edit` check routes, and `/v1/site/status`. `allow` continues the Discourse action, `block` adds a validation error, and the recognised legacy `review` decision is allowed through this synchronous gate. The plugin does not put `review` decisions into Discourse’s native review queue and does not synchronize either moderation system. Unknown decisions are treated as service failures. The plugin does not create local scoring, confidence thresholds, or shadow decisions. A stable per-check request ID is reused across endpoint retries so Forum Fortress can deduplicate one logical check.

Protected actions wait synchronously for a decision before their Discourse save can complete; checks are not asynchronous or zero-latency. The normal total timeout is configurable from 1 to 30 seconds and defaults to 5 seconds. Each regional check attempt is capped at 1 second within that total budget. First-time bootstrap has a separate 30-second total bound so edge-to-control provisioning can complete without lengthening normal posting requests. A ten-minute scheduled job retries incomplete bootstrap state; authenticated heartbeat attempts are limited to hourly on standard plans and every ten minutes on Pro or MultiMod. Global requests use `api.ffapi.net`. Regional requests remain locked unless global fallback is enabled, when they may also try the global API route. The plugin does not probe health routes or fetch an endpoint catalogue. With fail-open enabled by default, network, timeout, malformed-response, and service errors allow the Discourse action to continue; the error is reduced to a sanitized code in hidden state and a generic application log entry. With fail-open disabled, the action receives a localized temporary-unavailable validation error.

## Privacy and data handling

Only fields already used by the Forum Fortress forum integrations are sent: the site domain and platform metadata; registration/profile identity fields (including username and email); account age and post count; request IP and user agent for new posts when Discourse supplies them; eligible submitted post content; and external links extracted from that content. Registration can include display name, bio, website, registration IP and email before the account is accepted. Profile checks include the account identity fields plus only the supported profile fields changed in that submission. Private-message content, content in access-restricted categories, arbitrary Discourse metadata, and rendered profile HTML are not sent.

The plugin does not add application-log entries containing raw emails, IP addresses, user agents, post bodies, links, or API keys. The API key uses Discourse's ordinary server-only secret site-setting mechanism. Forum Fortress is an external service dependency; administrators should review [Privacy and network access](https://forumfortress.com/docs/privacy-network/) and the [Privacy Policy](https://forumfortress.com/privacy/) before enabling it.

Forum Fortress keeps the public visitor IP supplied by Discourse. If Discourse sees a non-public or missing visitor IP and the connection comes from a non-public peer, it checks `X-Forwarded-For`, `Forwarded`, `X-Real-IP`, `CF-Connecting-IP` and `True-Client-IP` in that order. Configure the reverse proxy to set these headers or strip any values supplied by visitors.

## Updating and compatibility

Back up the site and run `./launcher rebuild app`; the normal rebuild process fetches the current plugin source. Update the plugin together with the Discourse version it targets, then re-run the admin connection test. The plugin targets current supported Discourse releases and declares a minimum of Discourse `2026.8.0`; older releases are not supported. Review the changelog and release notes before upgrading across a major Discourse change.

## Public CI and release validation

Public GitHub Actions uses the standard Discourse plugin workflow. It runs the repository's JavaScript, stylesheet, type, Ruby and formatting checks, then installs the plugin against current Discourse core to validate database creation and migrations, Zeitwerk eager loading and reloading, and boot compatibility. Comprehensive behavioural, security and service-integration regression tests remain private and are not represented by the public CI badge. Because this repository does not publish those RSpec or QUnit suites, those workflow stages are skipped.

Version 1.0.5 was tested on Discourse **2026.10.2** with PostgreSQL and Redis.
The native tests covered repeated signup validation, protected users and
content, separate enforcement modes, tenant isolation, restoration history,
and receipt rollback and retry. The upgrade from public 1.0.4 preserved site
identity, content and the selected repeat-offender setting. The lifecycle
tests also exercised concurrent Sidekiq workers, moderator restoration,
suspension reversal and native uninstall.

## Known limitations

- No private-message checks, signature checks, moderation-queue synchronization, or post-creation telemetry reports.
- Staged-user and automated/system flows are intentionally excluded and need a real site review if a deployment wants different policy.
- OAuth/SSO and unusual import/API creation paths should be exercised on the eventual test instance.
- Out-of-band model saves with no explicit acting user are deliberately skipped. Queued-post approval and non-standard plugins that bypass `NewPostManager` or `PostRevisor` need integration validation.
- A signed-in visual pass and live portal handoff should still be repeated after each deployment.

## License

The Forum Fortress plugin is free and open-source software licensed under the
GNU General Public License, version 2 or later (`GPL-2.0-or-later`). See
`LICENSE` for the complete licence and `NOTICE` for the copyright, service and
trademark boundary.

The Forum Fortress hosted service is separate and is governed by its service
terms. The plugin licence does not provide a subscription, credentials, access
to private backend code, or permission to imply that a fork is an official
Forum Fortress release.

Contributions are submitted under `GPL-2.0-or-later`; contributors retain their
copyright. This project does not require a contributor licence agreement or
copyright assignment. See `CONTRIBUTING.md`.
