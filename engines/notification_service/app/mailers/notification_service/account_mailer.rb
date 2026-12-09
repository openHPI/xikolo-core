# frozen_string_literal: true

module NotificationService
class AccountMailer < ApplicationMailer # rubocop:disable Layout/IndentationWidth
  include NotificationService::MailerHelper

  layout 'notification_service/mailer'

  def password_reset(user, url)
    return unless user['email'] # deleted user

    send_action_email(:password_reset, user['email'], user['language'], url)
  end

  def account_reactivation(user, url)
    return unless user.email # deleted user

    send_action_email(:account_reactivation, user.email, user.language, url)
  end

  def confirm_email(user, address, url)
    send_action_email(:confirm_email, address, user['language'], url)
  end

  def welcome_email(user, mandatory_fields, url)
    @mandatory_fields = mandatory_fields
    @url = url

    I18n.with_locale(get_language(user['language'])) do
      translation_key = 'notification_service.notifications.account_mailer.welcome_email'
      subject = t("#{translation_key}.subject", site_name: Xikolo.config.site_name)
      header_label = t("#{translation_key}.mailheader_type", site_name: Xikolo.config.site_name)
      mail(to: user['email'], subject:) do |format|
        format.text { render template: 'notification_service/account_mailer/welcome_email' }
        format.html do
          render template: 'mailers/account_welcome', layout: 'mailer',
            locals: {url:, mandatory_fields:, subject:, header_label:, show_notification_settings: true}
        end
      end
    end
  end

  private

  def send_action_email(action, email, language, url)
    @url = url

    I18n.with_locale(get_language(language)) do
      translation_key = "notification_service.notifications.account_mailer.#{action}"
      subject = t("#{translation_key}.subject", site_name: Xikolo.config.site_name)
      header_label = t("#{translation_key}.link")
      mail(to: email, subject:) do |format|
        format.text { render template: "notification_service/account_mailer/#{action}" }
        format.html do
          render template: 'mailers/account_action', layout: 'mailer',
            locals: {url:, subject:, header_label:, translation_key:, show_notification_settings: true}
        end
      end
    end
  end
end
end
