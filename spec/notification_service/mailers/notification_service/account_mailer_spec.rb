# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NotificationService::AccountMailer, type: :mailer do
  describe '#password_reset' do
    subject(:mail) { described_class.password_reset(user, reset_url) }

    let(:user) { {'email' => 'learner@example.org', 'language' => 'de'} }
    let(:reset_url) { 'https://xikolo.de/reset?token=example&lang=de' }

    it 'renders the localized reset link in both parts with the shared HTML header and footer' do
      html = Nokogiri::HTML(mail.html_part.decoded)

      expect(html.at_css('html')['lang']).to eq('de')
      expect(html.at_css('a[href*="/reset"]')).to have_attributes(text: 'Passwort zurücksetzen')
      expect(html.at_css('a[href*="/reset"]')['href']).to eq(reset_url)
      expect(mail.text_part.decoded).to include(reset_url)
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
      expect(html.at_css('img[src*="logo-white"]')).to be_present
      expect(html.at_css('a[href="https://xikolo.de/preferences"]')).to be_present
      expect(html.at_css('a[href*="/helpdesk"]')).to be_present
    end
  end

  describe '#confirm_email' do
    subject(:mail) { described_class.confirm_email(user, address, confirmation_url) }

    let(:user) { {'email' => 'old@example.org', 'language' => 'en'} }
    let(:address) { 'new@example.org' }
    let(:confirmation_url) { 'https://xikolo.de/confirm?token=example&lang=en' }

    it 'sends both versions to the address being confirmed' do
      html = Nokogiri::HTML(mail.html_part.decoded)

      expect(mail.to).to eq([address])
      expect(html.at_css('a[href*="/confirm"]')['href']).to eq(confirmation_url)
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
      expect(html.at_css('img[src*="logo-white"]')).to be_present
      expect(html.at_css('a[href="https://xikolo.de/preferences"]')).to be_present
      expect(mail.text_part.decoded).to include(confirmation_url, 'Support: https://open.hpi.de/helpdesk')
    end
  end

  describe '#welcome_email' do
    subject(:mail) { described_class.welcome_email(user, mandatory_fields, confirmation_url) }

    let(:user) { {'email' => 'learner@example.org', 'language' => 'en'} }
    let(:mandatory_fields) { false }
    let(:confirmation_url) { 'https://xikolo.de/confirm?token=example&lang=en' }
    let(:profile_step) { 'Follow the on-screen instructions to complete your profile.' }

    it 'includes the confirmation link and profile step in both formats' do
      html = Nokogiri::HTML(mail.html_part.decoded)

      expect(mail.to).to eq([user['email']])
      expect(mail.subject).to eq('Welcome to Xikolo')
      expect(html.at_css('a[href*="/confirm"]')['href']).to eq(confirmation_url)
      expect(html.text).to include(profile_step)
      expect(html.at_css('img[src*="logo-white"]')).to be_present
      expect(html.at_css('a[href="https://xikolo.de/preferences"]')).to be_present
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
      expect(mail.text_part.decoded).to include(confirmation_url, profile_step)
    end

    context 'without a confirmation URL and with mandatory fields enabled' do
      let(:confirmation_url) { nil }
      let(:mandatory_fields) { true }

      it 'omits the optional content and retains the other onboarding steps' do
        html = Nokogiri::HTML(mail.html_part.decoded)
        text = mail.text_part.decoded

        expect(html.text).not_to include('Confirm e-mail', profile_step)
        expect(text).not_to include('please confirm your e-mail address', profile_step)
        expect(html.text).to include('Enroll for a course that interests you.')
        expect(text).to include('Enroll for a course that interests you.')
      end
    end
  end

  describe '#account_reactivation' do
    subject(:mail) { described_class.account_reactivation(user, login_url) }

    let(:login_url) { 'https://xikolo.de/sessions/new' }
    let(:user) { create(:'account_service/user') }

    it 'renders the headers correctly' do
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(%w[no-reply@xikolo.de])
      expect(mail.subject).to eq('Your Xikolo account has been reactivated')
    end

    it 'renders the body correctly' do
      expect(conv_str(mail.html_part)).to include('Your account has been reactivated.')
      html = Nokogiri::HTML(mail.html_part.decoded)
      expect(html.at_css('a[href*="/sessions/new"]')['href']).to eq(login_url)
      expect(html.at_css('a[href="https://xikolo.de/preferences"]')).to be_present
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil

      expect(conv_str(mail.text_part)).to include('Your account has been reactivated.')
      expect(conv_str(mail.text_part)).to include(login_url)
    end

    context 'for a German user' do
      let(:user) { create(:'account_service/user', language: 'de') }

      it 'has German subject and body' do
        expect(mail.subject).to eq('Ihr Xikolo Benutzerkonto wurde reaktiviert')

        expect(conv_str(mail.html_part)).to include('Ihr Benutzerkonto wurde reaktiviert.')
        expect(conv_str(mail.text_part)).to include('Ihr Benutzerkonto wurde reaktiviert.')
      end
    end
  end
end
