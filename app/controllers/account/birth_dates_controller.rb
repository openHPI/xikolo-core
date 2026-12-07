# frozen_string_literal: true

module Account
  ##
  # Users have to provide their date of birth. Accounts created before it
  # became mandatory are sent here to add it, including the guardian consent
  # when they turn out to be underage.
  class BirthDatesController < Abstract::FrontendController
    before_action :ensure_logged_in

    def show
      @birth_date = BirthDateForm.new(user:)
    end

    def update
      @birth_date = BirthDateForm.new(user:, **birth_date_params.to_h.symbolize_keys)

      return render :show, status: :unprocessable_content unless @birth_date.save

      redirect_to redirect_url, status: :see_other
    end

    private

    def birth_date_params
      params.expect(birth_date: %i[born_at guardian_consent])
    end

    def user
      @user ||= AccountService::User.find(current_user.id)
    end
  end
end
