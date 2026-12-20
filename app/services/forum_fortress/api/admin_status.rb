# frozen_string_literal: true

require "digest"

module ForumFortress
  module Api
    module AdminStatus
      module_function

      def identity(domain, site_id, api_key)
        Digest::SHA256.hexdigest([domain, site_id, api_key].join("\n"))
      end

      def fields(source, keys)
        source.slice(*keys).select { |_, value| value.nil? || value.is_a?(String) || value.is_a?(Numeric) || value == true || value == false }
      end

      def display_status(raw)
        status = fields(raw, %w[site_id plan mode account_state registration_required registration_pending registration_pending_until registration_resend_at trial_ends_at trial_revert_plan plan_renews_at plan_ends_at next_plan next_plan_at status_generated_at attack_mode_active key_type autoblock_limit])
        {
          "stats" => %w[current_month_checks allows blocks],
          "plan_enforcement" => %w[limit_reached daily_resets_at monthly_resets_at monthly_checks_unlimited blocks_today autoblock_limit checks_today checks_this_month monthly_check_limit daily_check_limit],
          "attack_mode" => %w[enabled expires],
          "host" => %w[matched plan_override],
          "limits" => %w[autoblock_per_day],
        }.each do |group, keys|
          status[group] = fields(raw[group], keys) if raw[group].is_a?(Hash)
        end
        if raw.dig("plan_enforcement", "reasons").is_a?(Array)
          status["plan_enforcement"]["reasons"] = raw["plan_enforcement"]["reasons"] & %w[autoblock_limit daily_checks_limit monthly_checks_limit]
        end
        status
      end

      def stale?(state, now)
        checked = state["status_at"].to_i
        status = state.fetch("status", {})
        return true if state["invalidated"] || checked.zero? || now - checked >= 3600
        return true if status["status_generated_at"].to_i.positive? && now - status["status_generated_at"].to_i >= 3600
        transitions = [status["trial_ends_at"], status["plan_renews_at"], status["plan_ends_at"], status["next_plan_at"], status["registration_pending_until"], status.dig("plan_enforcement", "daily_resets_at"), status.dig("plan_enforcement", "monthly_resets_at"), status.dig("attack_mode", "expires")]
        transitions.any? { |at| at.is_a?(Integer) && checked < at && at <= now } || Time.at(checked).utc.to_date != Time.at(now).utc.to_date
      end

      def display_release(raw, version)
        latest = raw["latest_version"].to_s
        return unless raw["platform"] == "discourse" && raw["current_version"] == version && latest.match?(/\A\d+\.\d+(?:\.\d+)?(?:-(?:alpha|beta|rc)\d+)?\z/i)
        url = "https://github.com/Forum-Fortress/discourse-forum-fortress/releases/tag/v#{latest}"
        return unless raw["download_url"] == url
        comparison = Gem::Version.new(version) <=> Gem::Version.new(latest)
        { "latest" => latest, "state" => comparison.negative? ? "available" : comparison.zero? ? "current" : "ahead", "url" => comparison.negative? ? url : nil }
      end

      def date(value)
        Time.at(value).utc.strftime("%d %b %Y, %H:%M UTC") if value.is_a?(Integer) && value.positive?
      end

      def view(state, connected, version, now)
        status = state.fetch("status", {})
        usage = status.fetch("plan_enforcement", {})
        stale = stale?(state, now)
        account = status["account_state"] || (status["registration_required"] == true && status["mode"] == "anonymous" ? "anonymous" : status["registration_required"] == true && status["mode"] == "registered" ? "recovery" : "unknown")
        account = "pending" if account == "anonymous" && state["pending_until"].to_i > now
        attack = !stale && (status["attack_mode_active"] == true || status.dig("attack_mode", "enabled") == true)
        limited = usage["limit_reached"] == true && !attack
        active = connected && !stale && !status["plan"].to_s.empty? && !status["key_type"].to_s.start_with?("offline") && status["key_type"] != "recovery" && (usage["limit_reached"] == false || attack)
        registration_allowed = connected && !stale && %w[anonymous pending recovery].include?(account) && now >= [state["resend_at"].to_i, status["registration_resend_at"].to_i].max
        release = state["release_version"] == version ? state.fetch("release", {}) : {}
        if state["release_at"].to_i.zero? || now - state["release_at"].to_i >= 86_400
          release = { "state" => state["release_at"].to_i.positive? ? "stale" : "unknown", "latest" => release["latest"] }
        end
        plan = status["plan"]
        rows = { "Plan" => plan.is_a?(String) && !plan.empty? ? plan.capitalize : "Unavailable" }
        rows["Account"] = "Email verified" if account == "linked" && !stale
        if status["trial_ends_at"]
          rows["Plan"] += " · Free trial" if status["trial_ends_at"].to_i > now && !stale
          rows[status["trial_ends_at"].to_i > now ? "Free trial ends" : "Trial ended"] = date(status["trial_ends_at"])
          rows["Next plan"] = status["trial_revert_plan"] if status["trial_revert_plan"]
        end
        rows[stale ? "Last known renewal" : "Plan renews"] = date(status["plan_renews_at"]) if status["plan_renews_at"]
        rows["Current plan ends"] = date(status["plan_ends_at"]) if status["plan_ends_at"]
        rows["Next plan"] = "#{status["next_plan"]} · #{date(status["next_plan_at"])}" if status["next_plan"] && status["next_plan_at"]
        rows["Automatic blocks today"] = "Unavailable"
        if (status.dig("limits", "autoblock_per_day") || status["autoblock_limit"]) == "unlimited"
          rows["Automatic blocks today"] = "Unlimited"
        elsif usage["blocks_today"].is_a?(Integer) && usage["autoblock_limit"].is_a?(Integer)
          limit = usage["autoblock_limit"]
          rows["Automatic blocks today"] = "#{[0, limit - usage["blocks_today"]].max} of #{limit} automatic blocks left today."
          rows["Automatic blocks today"] += " After #{limit}, some spam may get through until the daily reset." if !attack && usage["blocks_today"] < limit
        end
        rows["Monthly checks"] = "Unavailable"
        if usage["monthly_checks_unlimited"] == true
          rows["Monthly checks"] = usage["checks_this_month"].is_a?(Integer) ? "#{usage["checks_this_month"]} used (unlimited)" : "Unlimited"
        elsif usage["checks_this_month"].is_a?(Integer) && usage["monthly_check_limit"].is_a?(Integer)
          rows["Monthly checks"] = "#{usage["checks_this_month"]} of #{usage["monthly_check_limit"]} used"
        end
        rows["Daily reset"] = date(usage["daily_resets_at"]) if usage["daily_resets_at"]
        rows["Monthly reset"] = date(usage["monthly_resets_at"]) if usage["monthly_resets_at"]
        rows["Host override"] = status.dig("host", "plan_override") if status.dig("host", "plan_override")
        rows["Last successful sync"] = date(state["status_at"]) || "Unavailable"
        release_labels = { "available" => "Plugin update available", "current" => "Plugin up to date", "ahead" => "Ahead of the published release", "stale" => "Release information is out of date", "unknown" => "Release information unavailable" }
        rows["Installed plugin"] = "#{version} · #{release_labels.fetch(release["state"], release_labels["unknown"])}#{" (#{release["latest"]})" if release["latest"]}"
        warnings = []
        if !connected
          warnings << "Connect Forum Fortress to view account and protection details."
        elsif stale
          warnings << "Connection or usage information is out of date. Refresh to check your protection."
        elsif attack
          warnings << "Attack Mode temporarily overrides plan-limit blocking restrictions."
        elsif limited
          warnings << "Protection limited. Some spam may get through until the relevant allowance resets."
          { "autoblock_limit" => "Daily automatic block allowance reached", "daily_checks_limit" => "Daily check allowance reached", "monthly_checks_limit" => "Monthly check allowance reached" }.each do |reason, label|
            next unless Array(usage["reasons"]).include?(reason)
            reset = date(usage[reason == "monthly_checks_limit" ? "monthly_resets_at" : "daily_resets_at"])
            warnings << "#{label}#{". Resets #{reset}" if reset}."
          end
          warnings << "Upgrade your plan in the portal to increase your allowances and maintain full protection." if status["plan"].to_s.downcase == "free"
        elsif !active
          warnings << "Protection could not be confirmed. Refresh to check the connection."
        end
        { card: { connected:, active:, limited:, stale:, account:, registration_allowed:, release: }, account_rows: rows.map { |label, value| { label:, value: } }, account_warnings: warnings, stats: status.fetch("stats", {}) }
      end
    end
  end
end
