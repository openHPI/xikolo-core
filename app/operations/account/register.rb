# frozen_string_literal: true

class Account::Register < ApplicationOperation
  NOTIFICATION_PREFERENCES = %w[
    notification.email.global
    notification.email.news.announcement
    notification.email.course.announcement
    notification.email.pinboard.new_answer
  ].freeze

  ##
  # Parameters:
  # - a filled-out Account::AccountForm object
  # - a hash of treatment names mapped to booleans (whether the user consented or not)
  # - whether the user agreed to receive email notifications
  # - a block that, given an email ID, can generate a confirmation URL
  #
  def initialize(form, treatments, confirm:, notification_emails: false)
    super()

    @form = form
    @treatments = treatments
    @notification_emails = notification_emails
    @confirm = confirm
  end

  Success = Class.new
  Login = Struct.new(:session)
  Failure = Struct.new(:errors)

  def call
    return result Failure.new(@form.errors) unless @form.valid?

    if missing_required_treatments?
      @form.errors.add :base, :invalid
      return result Failure.new(@form.errors)
    end

    user = account_api.rel(:users).post(@form.to_resource)
    policy = account_api.rel(:policies).get.then(&:first)

    [
      load_email(user.value!).then do |email|
        trigger_welcome_mail user.value!, email if email
      end,
      consent!(user.value!),
      enable_notifications!(user.value!),
      accept_policy!(user.value!, policy.value!),
    ].compact.each(&:value!)

    result Success.new
  rescue Restify::ResponseError => e
    result handle_error(e)
  end

  private

  # Required treatments need explicit consent, so registration is refused
  # as long as one of them has not been ticked.
  def missing_required_treatments?
    AccountService::Treatment.where(required: true).pluck(:name).any? {|name| !@treatments[name] }
  end

  def load_email(user)
    user.rel(:emails).get.then(&:first)
  end

  def consent!(user)
    return if @treatments.blank?

    consents = @treatments.map do |name, consented|
      {name:, consented:}
    end

    user.rel(:consents).patch(consents)
  end

  def enable_notifications!(user)
    return unless @notification_emails

    user.rel(:preferences).patch({
      properties: NOTIFICATION_PREFERENCES.index_with('true'),
    })
  end

  def accept_policy!(user, policy)
    return unless policy

    user.rel(:self).patch({accepted_policy_version: policy['version']})
  end

  def trigger_welcome_mail(user, email)
    NotificationService::SendWelcomeEmailJob.perform_later(
      user['id'], @confirm.call(email['id'].to_s)
    )
  end

  def handle_error(exception)
    # When the email is already known, the user is probably mistaking the
    # registration form as a login form. If we can log them in using the given
    # credentials, we silently do so instead of complaining.
    if exception.errors['email']&.first == 'has already been taken'
      if (session = try_authenticate)
        return Login.new(session)
      end

      exception.errors['email'][0] = 'already_taken'
    end

    @form.remote_errors exception.errors

    Failure.new(@form.errors)
  end

  def try_authenticate
    return if @form.email.blank? || @form.password.blank?

    result = Authentication::Credentials.call(ident: @form.email, password: @form.password)
    result.session if result.authenticated?
  end

  def account_api
    @account_api ||= Xikolo.api(:account).value!
  end
end
