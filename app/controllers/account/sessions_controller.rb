# frozen_string_literal: true

class Account::SessionsController < Abstract::FrontendController
  include SessionHelper

  skip_before_action :verify_authenticity_token, only: [:authorization_callback]

  before_action :check_logged, only: [:new]

  def new
    if session[:login_failed]
      session.delete(:login_failed)
      return
    end

    @redirect_param = target_url

    if params[:connect_auth_id] && request.post?
      add_flash_message :notice, t(
        :'flash.notice.login_connect_auth',
        brand: Xikolo.config.site_name,
        provider: t(:"account.sessions.auth_connect.provider_label.#{params[:provider]}")
      )
      @connect_auth_id = params[:connect_auth_id]
    end

    if session[:saml_uid] && request.get?
      @authorization = AccountService::Authorization.find_by(uid: session[:saml_uid])

      # Do not offer to connect an already connected authorization!
      render 'auth_connect' if @authorization&.user_id.blank?
    end
  end

  def create
    handle! Authentication.from_params(login)
  rescue Authentication::UnsupportedAuthMethod => e
    # The error can be thrown when incomplete parameters are passed (for
    # example, only "password" but no "email"). This should never happen
    # in normal requests and might indicate broken or invalid forms.
    ::Sentry.capture_exception(e)

    return_to_login_form
  rescue ActiveRecord::RecordNotFound
    # The authorization the user wanted to connect to does not exist anymore,
    # e.g. because the form was open while it was deleted.
    return_to_login_form
  end

  def destroy
    logout
    add_flash_message :notice, t(:'flash.success.logged_out')
    redirect_to after_sign_out_path, status: :see_other
  end

  def authorization_callback
    handle! Authentication::OmniAuth.call(request.env['omniauth.auth'], current_user:)
  end

  private

  # This overwrites a method from
  # `ActionController::RequestForgeryProtection`. We don't need to
  # redirect via `#login_url`, since this can only happen with a native
  # login form, not with the SSO-based authentication.
  def handle_unverified_request
    case params[:action]
      when 'create'
        add_flash_message :error, t(:'flash.error.session_expired')
        redirect_to new_session_url, status: :see_other
      else
        super
    end
  end

  def check_logged
    redirect_to target_url, status: :see_other if current_user.authenticated?
  end

  def login
    params[:login]&.permit(
      :authorization,
      :autocreate,
      :connect_auth_id,
      :email,
      :password,
      :redirect_url
    ) || {}
  end

  def target_url(fallback: dashboard_url)
    redirect_url || cookie_url || fallback
  end

  def cookie_url
    return if cookies.signed[:stored_location].blank?

    URI.join(request.base_url, cookies.signed[:stored_location]).to_s
  end

  def redirect_url
    return if redirect_param.blank?

    uri  = URI.parse(URI.decode_www_form_component(redirect_param))
    base = URI.parse(request.base_url)

    return if uri.host.present? && uri.host != base.host

    base.path  = uri.path
    base.query = uri.query

    base.to_s
  rescue URI::InvalidURIError
    nil
  end

  def redirect_param
    if login[:redirect_url].present?
      login[:redirect_url]
    elsif params[:redirect_url].present?
      params[:redirect_url]
    elsif params[:to].present?
      params[:to]
    end
  end

  def return_to_login_form
    add_flash_message :error, t(:'flash.error.generic')
    redirect_to new_session_path, status: :see_other
  end

  def handle!(result)
    if result.authenticated?
      handle_authenticated!(result)
    elsif result.new_authorization? && current_user.logged_in?
      handle_new_authorization!(result)
    else
      handle_failure!(result)
    end
  end

  def handle_authenticated!(result)
    assign_session!(result.session)

    connect_auth_id = login[:connect_auth_id]
    authorization = connect_auth_id && AccountService::Authorization.find(connect_auth_id)
    authorization ||= result.authorization if result.new_authorization?

    # Connecting an authorization can be refused, which redirects on its own.
    return if authorization && !connect_authorization(authorization, result.session.user_id)

    # Users who connected an authorization while logged in belong on their profile.
    fallback = current_user.logged_in? ? dashboard_profile_url : dashboard_url
    redirect_after_login fallback
  end

  def handle_failure!(result)
    if result.user_creation_required?
      # For SLO support, the name of the authorization provider is copied to the user's cookie.
      # Additionally, preserving the SAML session allows to identify the authorization based on the SAML uid later on
      # without exposing the authorization ID anymore.
      preserve_saml_session
      # This is the case where users connect a new authorization to either an existing account (where the email address
      # differs from the email address the SAML provider passed on) or to a new account that still needs to be created.
      # The controller will render the 'auth_connect' template to let user decide between these two connection options.
      redirect_to new_session_url, status: :see_other
    else
      ActiveSupport::Notifications.instrument('login.failure',
        remote_ip: request.remote_ip,
        email: login[:email])
      session[:login_failed] = true
      store_location(redirect_param)
      # This can also happen for SSO authentication, i.e., when native
      # login is disabled.
      redirect_external(
        login_url,
        error: format_error_message(result.error_code)
      )
    end
  end

  def handle_new_authorization!(result)
    return unless connect_authorization(result.authorization, current_user.id)

    redirect_after_login dashboard_profile_url
  end

  ##
  # Connects an authorization to an account and confirms it to the user.
  # Returns false after redirecting if the authorization's e-mail address
  # already belongs to a different account.
  #
  def connect_authorization(authorization, user_id)
    authorization.update!({user_id:})

    add_flash_message :success, t(:'flash.success.auth_added',
      provider: t(:"account.sessions.auth_connect.provider_label.#{authorization.provider}"))
    true
  rescue ActiveRecord::RecordInvalid => e
    # If there is already an account with the authorization's email address,
    # don't add the authorization to the current user
    raise unless e.record.errors['provider'].include?(AccountService::Authorization::EMAIL_ALREADY_USED)

    add_flash_message :error,
      t(:'flash.error.enterprise_login_already_assigned', site_name: Xikolo.config.site_name)
    redirect_to dashboard_url, status: :see_other
    false
  end

  def redirect_after_login(fallback = dashboard_url)
    target = target_url(fallback:)
    cookies.delete :stored_location if cookies.signed[:stored_location]
    redirect_to target, status: :see_other
  end

  # Clear all information within the user's cookie except for the SAML session
  def assign_session!(new_session)
    preserve_saml_session do
      reset_session
      session[:id] = new_session.id
    end
  end

  def format_error_message(code)
    case code
      when :invalid_credentials
        t :'flash.error.invalid_credentials'

      when :unconfirmed_user
        verifier = ::Account::ConfirmationsController.verifier
        payload = verifier.generate(login[:email].to_s, expires_in: 1.hour)

        t :'flash.error.unconfirmed_user',
          url: new_account_confirmation_path(request: payload)

      when :invalid_digest
        t :'flash.error.invalid_digest', url: new_account_reset_path

      when :banned_user
        t :'flash.error.banned_user'

      else
        t :'flash.error.generic'
    end
  end
end
