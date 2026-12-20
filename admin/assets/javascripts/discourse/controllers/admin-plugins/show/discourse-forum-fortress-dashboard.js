import { tracked } from "@glimmer/tracking";
import Controller from "@ember/controller";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";

export default class AdminPluginsShowDiscourseForumFortressDashboardController extends Controller {
  @tracked model;
  @tracked testing = false;
  @tracked testResult;
  @tracked registrationEmail = "";
  @tracked accountBusy = false;
  @tracked accountMessage = "";

  get pending() {
    return this.model?.card?.account === "pending";
  }
  get anonymousActive() {
    return (
      this.model?.card?.account === "anonymous" && this.model?.card?.active
    );
  }
  get canRegister() {
    return ["anonymous", "pending", "recovery"].includes(
      this.model?.card?.account
    );
  }
  get registerLabel() {
    return this.pending
      ? "Resend confirmation"
      : this.model?.card?.account === "recovery"
        ? "Re-register"
        : "Register free";
  }
  get refreshLabel() {
    return this.pending ? "I’ve confirmed — refresh" : "Refresh status";
  }
  get protectionState() {
    return this.model?.card?.active
      ? "active"
      : this.model?.card?.limited
        ? "limited"
        : "attention";
  }
  get accountLinked() {
    return this.model?.card?.account === "linked";
  }
  get accountUnknown() {
    return this.model?.card?.account === "unknown";
  }
  get accountRecovery() {
    return this.model?.card?.account === "recovery";
  }
  get protectionLabel() {
    return this.model?.card?.active
      ? "Protection active"
      : this.model?.card?.limited
        ? "Protection limited"
        : "Protection needs attention";
  }
  get registerDisabled() {
    return this.accountBusy || !this.model?.card?.registration_allowed;
  }

  @action
  updateEmail(event) {
    this.registrationEmail = event.target.value;
  }

  @action
  async registerAccount(event) {
    event.preventDefault();
    if (this.registerDisabled) return;
    this.accountBusy = true;
    this.accountMessage = "";
    try {
      const result = await ajax("/forum-fortress/register.json", {
        method: "POST",
        data: { email: this.registrationEmail },
      });
      this.registrationEmail = "";
      this.model = result.dashboard;
      this.accountMessage = result.registration_pending
        ? "Check your email to finish registration."
        : "Refresh account status to confirm registration.";
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.accountBusy = false;
    }
  }

  @action
  async refreshAccount() {
    this.accountBusy = true;
    try {
      this.model = await ajax("/forum-fortress/refresh.json", {
        method: "POST",
      });
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.accountBusy = false;
    }
  }

  @action
  async openPortal() {
    const opened = window.open("about:blank", "_blank");
    if (!opened) {
      this.accountMessage =
        "Allow a new tab to open the Forum Fortress portal.";
      return;
    }
    opened.opener = null;
    try {
      const result = await ajax("/forum-fortress/portal.json", {
        method: "POST",
      });
      opened.location.replace(result.portal_url);
    } catch (error) {
      opened.close();
      popupAjaxError(error);
    }
  }

  get connectionState() {
    if (!this.model?.enabled) {
      return "disabled";
    }

    if (this.testResult?.ok) {
      return "connected";
    }

    if (this.testResult && !this.testResult.ok) {
      return "unreachable";
    }

    if (this.model.configured && this.model.site_registered) {
      return "configured";
    }

    return "setup";
  }

  get connectionClass() {
    return `forum-fortress-admin__pill--${this.connectionState}`;
  }

  get connectionLabel() {
    return `forum_fortress.admin.connection_states.${this.connectionState}`;
  }

  get communicationLabel() {
    if (this.testResult?.ok) {
      return "forum_fortress.admin.reachable";
    }

    if (this.testResult && !this.testResult.ok) {
      return "forum_fortress.admin.unreachable";
    }

    return "forum_fortress.admin.not_tested";
  }

  get preferredEndpoint() {
    return this.model?.preferred_endpoint || null;
  }

  @action
  async testConnection() {
    this.testing = true;
    this.testResult = undefined;

    try {
      this.testResult = await ajax("/forum-fortress/test.json", {
        method: "POST",
      });
    } catch (error) {
      this.testResult = { ok: false, error_code: "connection_failed" };
      popupAjaxError(error);
    } finally {
      try {
        this.model = await ajax("/forum-fortress/refresh.json", {
          method: "POST",
        });
      } catch {
        // Keep the last safe status model if the refresh fails.
      }
      this.testing = false;
    }
  }
}
