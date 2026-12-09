# frozen_string_literal: true

require 'spec_helper'

describe 'Course Announcement Mail', type: :request do
  let(:author_email) { 'adam@example.org' }
  let(:kevins_properties) { {} }
  let(:course) { create(:course, title: 'A Course') }
  let(:course_id) { course.id }
  let(:author) { create(:'account_service/user', display_name: 'A. Admin', primary_email_address: author_email) }
  let(:announcement) do
    create(:'news_service/news', :published, author_id: author.id, course_id: course_id, translations: false)
  end
  let(:announcement_id) { announcement.id }
  let(:notification_disable_link_base) { 'https://xikolo.de/notification_user_settings/disable' }

  let(:message) do
    {
      id: announcement_id,
      title: {'en' => 'Test Title', 'de' => 'Test Titel'},
      author_id: author.id,
      course_id:,
      timestamp: Time.zone.now,
    }
  end
  let(:publish) do
    lambda do
      perform_enqueued_jobs do
        NotificationService::AnnouncementJob.perform_later(message)
      end
    end
  end

  before do
    announcement.translations.create!(title: 'Test Title', locale: 'en',
      text: '**bold** Click on https://www.example.com to learn more')
    announcement.translations.create!(title: 'Test Titel', locale: 'de', text: '**fett**')
    kevin = create(:'account_service/user', display_name: 'Kevin Cool', primary_email_address: 'kevin.cool@example.com', preferences: kevins_properties)
    tom = create(:'account_service/user', display_name: 'Tom Teacher', primary_email_address: 'tom@example.com', language: 'de')
    john = create(:'account_service/user', display_name: 'John Smith', primary_email_address: 'john.smith1@example.com')
    [kevin, tom, john].each {|user| create(:enrollment, user_id: user.id, course:) }
  end

  it 'sends a mail to each enrolled user' do
    publish.call

    expect(mails.size).to eq 3
    expect(mails.flat_map(&:to)).to match_array \
      %w[kevin.cool@example.com tom@example.com john.smith1@example.com]
    johns_mail = mails.find {|message| message.to.include?('john.smith1@example.com') }
    johns_email = AccountService::Email.find_by!(address: 'john.smith1@example.com')
    expect(conv_str(johns_mail.html_part)).to include 'Test Title'
    expect(johns_mail.subject).to eq 'Test Title: A Course'

    # Not a test mail
    expect(conv_str(johns_mail.html_part)).not_to include 'This is a test message, only you received this!'

    # Links are tracked
    expect(conv_str(johns_mail.text_part)).to include "&tracking_user=#{short_uuid(johns_email.user_id)}"

    # URLs are linkified
    expect(conv_str(johns_mail.html_part)).to include 'Click on <a href='
  end

  context 'when recipients span multiple pages' do
    let(:page_url) do
      api = restify_with_headers(course_service_url).get.value!
      api.rel(:enrollments).expand(course_id:, per_page: 2)
    end
    let(:message) { super().merge(page: page_url.to_s) }

    it 'delivers to the recipients on each page' do
      publish.call

      expect(mails.size).to eq 3
    end
  end

  it 'sends email only once even on multiple send' do
    publish.call
    publish.call

    expect(mails.size).to eq 3
  end

  context 'with an archived user' do
    before do
      user = create(:'account_service/user', archived: true)
      create(:enrollment, user_id: user.id, course:)
      user.emails.destroy_all
    end

    it 'sends email normally but ignores the deleted user' do
      publish.call

      expect(mails.size).to eq 3

      api = restify_with_headers(notification_service_url).get.value!

      stats = api.rel(:mail_log_stats).get({news_id: announcement_id}).value!
      expect(stats['count']).to eq 4
      expect(stats['success_count']).to eq 3
      expect(stats['disabled_count']).to eq 1
      expect(stats['error_count']).to eq 0
    end
  end

  context 'when a mail for Kevin has already been sent' do
    before do
      NotificationService::MailLog.where(news_id: announcement_id).delete_all

      NotificationService::MailLog.create(
        user_id: AccountService::Email.find_by!(address: 'kevin.cool@example.com').user_id,
        news_id: announcement_id,
        course_id:,
        state: 'success',
        key: 'course.announcement'
      )
    end

    it 'does not send another mail to Kevin' do
      publish.call

      expect(mails.size).to eq 2
      expect(mails.flat_map(&:to)).to match_array \
        %w[tom@example.com john.smith1@example.com]
    end
  end

  context 'when a mail for Kevin has been queued, but not yet sent' do
    before do
      NotificationService::MailLog.create(
        user_id: AccountService::Email.find_by!(address: 'kevin.cool@example.com').user_id,
        news_id: announcement_id,
        state: 'queued'
      )
    end

    it 'does not send another mail to Kevin' do
      publish.call

      expect(mails.size).to eq 2
      expect(mails.flat_map(&:to)).to match_array \
        %w[tom@example.com john.smith1@example.com]
    end
  end

  context 'Kevin has unsubscribed to course announcements' do
    let(:kevins_properties) { {'notification.email.course.announcement' => 'false'} }

    it 'excludes users who unsubscribed to course announcements in their settings' do
      publish.call

      expect(mails.size).to eq 2
      expect(mails.flat_map(&:to)).to match_array \
        %w[tom@example.com john.smith1@example.com]
      johns_mail = mails.find {|message| message.to.include?('john.smith1@example.com') }
      expect(conv_str(johns_mail.html_part)).to include 'Test Title'
      expect(johns_mail.subject).to eq 'Test Title: A Course'
    end
  end

  it 'includes the course title' do
    publish.call
    expect(conv_str(mail.html_part)).to include 'A Course'
  end

  context 'with translations' do
    it 'translates email\'s subject' do
      publish.call

      english_mail = mails.find {|m| m.to[0].eql? 'kevin.cool@example.com' }
      german_mail = mails.find {|m| m.to[0].eql? 'tom@example.com' }
      french_mail = mails.find {|m| m.to[0].eql? 'john.smith1@example.com' }

      expect(english_mail.subject).to eq 'Test Title: A Course'
      expect(german_mail.subject).to eq 'Test Titel: A Course'
      # french is not in available locales,
      # so should fallback to default_locale (en)
      expect(french_mail.subject).to eq 'Test Title: A Course'
    end
  end

  it 'includes disable links' do
    publish.call

    expect(mails.size).to eq 3

    expect(conv_str(mail.html_part)).to include mail.to.first
    expect(conv_str(mail.html_part)).to include notification_disable_link_base
  end

  it 'translates disable links' do
    publish.call

    english_mail = mails.find {|m| m.to[0].eql? 'kevin.cool@example.com' }
    expect(conv_str(english_mail.html_part)).to include 'you are signed up at Xikolo with your address kevin.cool@example.com'
    expect(conv_str(english_mail.html_part)).to include 'receive further course announcements'
    expect(conv_str(english_mail.html_part)).to include 'receive any further emails at all'

    german_mail = mails.find {|m| m.to[0].eql? 'tom@example.com' }
    expect(conv_str(german_mail.html_part)).to include 'weil Sie mit Ihrer E-Mail-Adresse tom@example.com bei Xikolo'
    expect(conv_str(german_mail.html_part)).to include 'Kursmitteilungen mehr erhalten möchten'
    expect(conv_str(german_mail.html_part)).to include 'überhaupt keine Benachrichtigungen per E-Mail'
  end

  it 'uses the shared design and preserves automatic text direction' do
    publish.call

    html = Nokogiri::HTML(mail.html_part.decoded)

    expect(html.css('div[dir="auto"]').map {|element| element.text.squish })
      .to include('Course Announcement A Course')
    expect(html.at_css('div[dir="auto"] > h1').text).to be_present
    expect(html.at_css('img[src*="logo-white"]')).to be_present
    expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
  end

  it 'updates the mail log so that progress can be checked in the frontend' do
    publish.call

    api = restify_with_headers(notification_service_url).get.value!

    stats = api.rel(:mail_log_stats).get({news_id: announcement_id}).value!
    expect(stats['count']).to eq 3
    expect(stats['success_count']).to eq 3
    expect(stats['disabled_count']).to eq 0
    expect(stats['error_count']).to eq 0
  end

  context 'as test mail' do
    let(:message) { super().merge test: true }

    it 'sends mail only to author' do
      publish.call

      expect(mails.flat_map(&:to)).to eq(['adam@example.org'])
      expect(conv_str(mail.html_part)).to include 'This is a test message, only you received this!'
    end
  end

  it 'includes the openHPI footer' do
    publish.call

    expect(conv_str(mail.html_part)).to include(
      'Prof. Dr. Tobias Friedrich',
      'Dr. Daniela Gerd tom Markotten',
      'Dr. Henrik Haenecke'
    )
  end

  context 'based on config' do
    before do
      xi_config <<~YML
        site_name: 'XiMOOCs'
        mailsender: 'foo@bar.com'
      YML
      publish.call
    end

    it 'includes the platform name in the disable link' do
      expect(conv_str(mail.html_part)).to include 'because you are signed up at XiMOOCs'
    end

    it 'sends from the configured email address' do
      expect(mail.from).to eq(['foo@bar.com'])
    end
  end
end
