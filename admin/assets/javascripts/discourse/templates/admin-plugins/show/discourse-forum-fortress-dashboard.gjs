import { on } from "@ember/modifier";
import { not } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default <template>
  <section class="forum-fortress-admin admin-detail">
    <div class="forum-fortress-admin__card forum-fortress-admin__hero">
      <div class="forum-fortress-admin__hero-header">
        <div class="forum-fortress-admin__mark" aria-hidden="true">
          <i></i>
          <i></i>
          <i></i>
        </div>

        <div class="forum-fortress-admin__hero-copy">
          <h2>{{i18n "forum_fortress.admin.overview"}}</h2>
          <p>{{i18n "forum_fortress.admin.tagline"}}</p>
        </div>

        <span
          class="forum-fortress-admin__pill {{@controller.connectionClass}}"
        >
          {{i18n @controller.connectionLabel}}
        </span>
      </div>

      <div class="forum-fortress-admin__actions">
        <DButton
          @action={{@controller.openPortal}}
          @disabled={{not @controller.model.configured}}
          @icon="arrow-up-right-from-square"
          @label="forum_fortress.admin.portal_login"
          class="btn-primary forum-fortress-admin__action forum-fortress-admin__action--portal"
        />
        <DButton
          @action={{@controller.testConnection}}
          @disabled={{not @controller.model.enabled}}
          @icon="plug"
          @isLoading={{@controller.testing}}
          @label="forum_fortress.admin.test_connection"
          class="btn-default forum-fortress-admin__action"
        />
        <DButton
          @href="/admin/plugins/discourse-forum-fortress/settings"
          @icon="gear"
          @label="forum_fortress.admin.settings_link_short"
          class="btn-default forum-fortress-admin__action"
        />
      </div>
    </div>

    {{#if @controller.testResult}}
      {{#if @controller.testResult.ok}}
        <div
          class="forum-fortress-admin__notice forum-fortress-admin__notice--success"
          role="status"
        >
          {{dIcon "circle-check"}}
          <span>{{i18n "forum_fortress.admin.test_success"}}</span>
        </div>
      {{else}}
        <div
          class="forum-fortress-admin__notice forum-fortress-admin__notice--error"
          role="alert"
        >
          {{dIcon "circle-exclamation"}}
          <span>{{i18n "forum_fortress.admin.test_failure"}}</span>
        </div>
      {{/if}}
    {{/if}}

    {{#if @controller.model.card.connected}}
      <section
        class="forum-fortress-admin__card forum-fortress-admin__account-card"
      >
        <div class="forum-fortress-admin__section-header">
          <h3>Account and protection</h3>
          <span
            class="forum-fortress-admin__account-state"
            data-state={{@controller.protectionState}}
          >{{@controller.protectionLabel}}</span>
        </div>
        <div class="forum-fortress-admin__account-body">
          {{#each @controller.model.account_warnings as |warning|}}
            <p class="forum-fortress-admin__account-warning">{{warning}}</p>
          {{/each}}
          {{#if @controller.anonymousActive}}
            <p>Link your email so you can sign in to Forum Fortress directly.
              Your forum is already protected.</p>
            <p>Registration is recommended and free. In the portal, you can
              review the reasons and details behind checks and report incorrect
              decisions. You can register without upgrading.</p>
          {{/if}}
          {{#if @controller.pending}}
            <p><strong>Check your email to finish registration.</strong>
              After confirming, refresh this page. To resend, enter the same
              email address again.</p>
          {{/if}}
          {{#if @controller.accountLinked}}
            <p><strong>Account linked</strong></p>
          {{/if}}
          {{#if @controller.accountUnknown}}
            <p>Account verification status is unavailable. Open the portal for
              account details.</p>
          {{/if}}
          {{#if @controller.accountRecovery}}
            <p>Confirm the email address to recover your Forum Fortress account.</p>
          {{/if}}
          {{#if @controller.accountMessage}}<p
              role="status"
            >{{@controller.accountMessage}}</p>{{/if}}
          <div class="forum-fortress-admin__account-actions">
            {{#if @controller.canRegister}}
              <form
                class="forum-fortress-admin__registration-form"
                {{on "submit" @controller.registerAccount}}
              >
                <div class="forum-fortress-admin__email-field">
                  <label for="ff-registration-email">Email address</label>
                  <input
                    id="ff-registration-email"
                    type="email"
                    maxlength="254"
                    autocomplete="email"
                    required
                    value={{@controller.registrationEmail}}
                    {{on "input" @controller.updateEmail}}
                  />
                </div>
                <button
                  type="submit"
                  class="btn btn-primary forum-fortress-admin__account-button"
                  disabled={{@controller.registerDisabled}}
                >{{@controller.registerLabel}}</button>
              </form>
            {{/if}}
            <DButton
              @action={{@controller.refreshAccount}}
              @disabled={{@controller.accountBusy}}
              @isLoading={{@controller.accountBusy}}
              @translatedLabel={{@controller.refreshLabel}}
              class="btn-default forum-fortress-admin__account-button"
            />
          </div>
        </div>
        <div class="forum-fortress-admin__metrics">
          {{#each @controller.model.account_rows as |row|}}
            <div class="forum-fortress-admin__metric"><span
              >{{row.label}}</span><strong>{{row.value}}</strong></div>
          {{/each}}
          {{#if @controller.model.card.release.url}}
            <div class="forum-fortress-admin__metric"><a
                href={{@controller.model.card.release.url}}
                target="_blank"
                rel="noopener noreferrer"
              >Download plugin update</a></div>
          {{/if}}
        </div>
      </section>
    {{/if}}

    <div class="forum-fortress-admin__card forum-fortress-admin__status-card">
      <div class="forum-fortress-admin__section-header">
        <div>
          <h3>{{i18n "forum_fortress.admin.site_status"}}</h3>
          <p>{{i18n "forum_fortress.admin.status_summary"}}</p>
        </div>
      </div>

      <div class="forum-fortress-admin__metrics">
        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.protection"}}</span>
          {{#if @controller.model.enabled}}
            <strong class="forum-fortress-admin__value--good">{{i18n
                "forum_fortress.admin.enabled"
              }}</strong>
          {{else}}
            <strong>{{i18n "forum_fortress.admin.disabled"}}</strong>
          {{/if}}
        </div>

        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.configuration"}}</span>
          {{#if @controller.model.configured}}
            <strong class="forum-fortress-admin__value--good">{{i18n
                "forum_fortress.admin.ready"
              }}</strong>
          {{else}}
            <strong>{{i18n "forum_fortress.admin.not_ready"}}</strong>
          {{/if}}
        </div>

        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.communication"}}</span>
          <strong>{{i18n @controller.communicationLabel}}</strong>
        </div>

        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.region"}}</span>
          <strong>{{@controller.model.region}}</strong>
        </div>

        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.endpoint"}}</span>
          {{#if @controller.preferredEndpoint}}
            <strong title={{@controller.preferredEndpoint}}>
              {{@controller.preferredEndpoint}}
            </strong>
          {{else}}
            <strong>{{i18n "forum_fortress.admin.automatic_selection"}}</strong>
          {{/if}}
        </div>

        <div class="forum-fortress-admin__metric">
          <span>{{i18n "forum_fortress.admin.fail_open"}}</span>
          {{#if @controller.model.fail_open}}
            <strong>{{i18n "forum_fortress.admin.fail_open_enabled"}}</strong>
          {{else}}
            <strong>{{i18n "forum_fortress.admin.fail_open_disabled"}}</strong>
          {{/if}}
        </div>
      </div>
    </div>

    <div class="forum-fortress-admin__lower-grid">
      <div
        class="forum-fortress-admin__card forum-fortress-admin__coverage-card"
      >
        <div class="forum-fortress-admin__section-header">
          <div>
            <h3>{{i18n "forum_fortress.admin.active_protection"}}</h3>
            <p>{{i18n "forum_fortress.admin.protection_summary"}}</p>
          </div>
        </div>

        <ul class="forum-fortress-admin__coverage">
          <li>
            <span class="forum-fortress-admin__coverage-icon">
              {{dIcon "user-plus"}}
            </span>
            <div>
              <strong>{{i18n "forum_fortress.admin.registration"}}</strong>
              <span>{{i18n "forum_fortress.admin.registration_help"}}</span>
            </div>
            <span class="forum-fortress-admin__coverage-state">
              {{#if @controller.model.enabled}}
                {{i18n "forum_fortress.admin.active"}}
              {{else}}
                {{i18n "forum_fortress.admin.paused"}}
              {{/if}}
            </span>
          </li>
          <li>
            <span class="forum-fortress-admin__coverage-icon">
              {{dIcon "comments"}}
            </span>
            <div>
              <strong>{{i18n "forum_fortress.admin.public_posts"}}</strong>
              <span>{{i18n "forum_fortress.admin.public_posts_help"}}</span>
            </div>
            <span class="forum-fortress-admin__coverage-state">
              {{#if @controller.model.enabled}}
                {{i18n "forum_fortress.admin.active"}}
              {{else}}
                {{i18n "forum_fortress.admin.paused"}}
              {{/if}}
            </span>
          </li>
          <li>
            <span class="forum-fortress-admin__coverage-icon">
              {{dIcon "pen"}}
            </span>
            <div>
              <strong>{{i18n "forum_fortress.admin.post_edits"}}</strong>
              <span>{{i18n "forum_fortress.admin.post_edits_help"}}</span>
            </div>
            <span class="forum-fortress-admin__coverage-state">
              {{#if @controller.model.enabled}}
                {{i18n "forum_fortress.admin.active"}}
              {{else}}
                {{i18n "forum_fortress.admin.paused"}}
              {{/if}}
            </span>
          </li>
          <li>
            <span class="forum-fortress-admin__coverage-icon">
              {{dIcon "address-card"}}
            </span>
            <div>
              <strong>{{i18n "forum_fortress.admin.profiles"}}</strong>
              <span>{{i18n "forum_fortress.admin.profiles_help"}}</span>
            </div>
            <span class="forum-fortress-admin__coverage-state">
              {{#if @controller.model.enabled}}
                {{i18n "forum_fortress.admin.active"}}
              {{else}}
                {{i18n "forum_fortress.admin.paused"}}
              {{/if}}
            </span>
          </li>
        </ul>
      </div>

      <div class="forum-fortress-admin__card forum-fortress-admin__next-step">
        <div class="forum-fortress-admin__section-header">
          <div>
            <h3>{{i18n "forum_fortress.admin.next_step"}}</h3>
            <p>{{i18n "forum_fortress.admin.next_step_summary"}}</p>
          </div>
        </div>

        <div class="forum-fortress-admin__next-step-body">
          {{#if @controller.model.enabled}}
            {{#if @controller.model.configured}}
              <div class="forum-fortress-admin__next-step-icon">
                {{dIcon "shield-halved"}}
              </div>
              <h4>{{i18n "forum_fortress.admin.ready_title"}}</h4>
              <p>{{i18n "forum_fortress.admin.ready_help"}}</p>
            {{else if @controller.model.bootstrap_authorized}}
              <div class="forum-fortress-admin__next-step-icon">
                {{dIcon "plug"}}
              </div>
              <h4>{{i18n "forum_fortress.admin.finish_setup"}}</h4>
              <p>{{i18n "forum_fortress.admin.bootstrap_authorized_help"}}</p>
            {{else}}
              <div class="forum-fortress-admin__next-step-icon">
                {{dIcon "gear"}}
              </div>
              <h4>{{i18n "forum_fortress.admin.finish_setup"}}</h4>
              <p>{{i18n "forum_fortress.admin.bootstrap_help"}}</p>
            {{/if}}
          {{else}}
            <div class="forum-fortress-admin__next-step-icon">
              {{dIcon "pause"}}
            </div>
            <h4>{{i18n "forum_fortress.admin.enable_protection"}}</h4>
            <p>{{i18n "forum_fortress.admin.disabled_help"}}</p>
          {{/if}}

          <DButton
            @href="/admin/plugins/discourse-forum-fortress/settings"
            @icon="gear"
            @label="forum_fortress.admin.settings_link"
            class="btn-default"
          />
        </div>
      </div>
    </div>
  </section>
</template>
