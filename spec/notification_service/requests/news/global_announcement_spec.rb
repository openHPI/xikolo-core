# frozen_string_literal: true

require 'spec_helper'

describe 'Global Announcement Mail', type: :request do
  let(:author_email) { 'admin@example.com' }
  let(:user_kevin_language) { 'en' }
  let(:course) { create(:course) }
  let(:author) { create(:'account_service/user', display_name: 'A. Admin', primary_email_address: author_email) }
  let(:announcement) do
    create(:'news_service/news', :published, author_id: author.id, course_id: nil, translations: false)
  end
  let(:announcement_id) { announcement.id }
  let(:notification_disable_link_base) { 'https://xikolo.de/notification_user_settings/disable' }

  let(:message) do
    {
      id: announcement_id,
      title: {'en' => 'Test Title', 'de' => 'Test Titel'},
      author_id: author.id,
      course_id: '',
      timestamp: Time.zone.now,
    }
  end
  let(:publish) do
    lambda do
      perform_enqueued_jobs do
        NotificationService::AnnouncementJob.perform_later(message.deep_symbolize_keys)
      end
    end
  end

  before do
    announcement.translations.create!(title: 'Test Title', locale: 'en',
      text: '**bold** Click on https://www.example.com to learn more')
    announcement.translations.create!(title: 'Test Titel', locale: 'de', text: '**fett**')
    create(:'account_service/user', display_name: 'Kevin Cool', primary_email_address: 'kevin.cool@example.com', language: user_kevin_language)
    tom = create(:'account_service/user', display_name: 'Tom Teacher', primary_email_address: 'tom@example.com')
    john = create(:'account_service/user', display_name: 'John Smith', primary_email_address: 'john.smith1@example.com')
    [author, tom, john].each {|user| create(:enrollment, user_id: user.id, course:) }
  end

  it 'sends email' do
    publish.call

    expect(mails.size).to eq 4
    expect(mails.flat_map(&:to)).to match_array \
      %w[admin@example.com kevin.cool@example.com
         tom@example.com john.smith1@example.com]
    johns_email = AccountService::Email.find_by!(address: 'john.smith1@example.com')
    johns_mail = find_mail_to(johns_email.address)
    expect(conv_str(johns_mail.html_part)).to include('Test Title')
    expect(johns_mail.subject).to include('Test Title')
    expect(johns_mail.subject).not_to include('You are receiving this email because')
    expect(conv_str(johns_mail.html_part)).not_to include('This is a test message, only you received this!')
    expect(conv_str(johns_mail.text_part)).to include("&tracking_user=#{short_uuid(johns_email.user_id)}")
    expect(conv_str(johns_mail.html_part)).to include('Click on <a href=')
    expect(johns_mail.header['Precedence'].value).to eq('bulk')
    expect(johns_mail.header['Auto-Submitted'].value).to eq('auto-generated')

    hash = Digest::SHA256.hexdigest("#{johns_email.uuid}#{johns_email.user_id}")
    unsubscribe_url = "#{notification_disable_link_base}?email=john.smith1%40example.com&hash=#{hash}&key=announcement"
    expect(johns_mail.header['List-Unsubscribe'].value).to eq("<#{unsubscribe_url}>")
  end

  context 'when recipients span multiple pages' do
    let(:page_url) do
      api = restify_with_headers(account_service_url).get.value!
      api.rel(:users).expand(confirmed: true, per_page: 2)
    end
    let(:message) { super().merge(page: page_url.to_s) }

    it 'delivers to the recipients on each page' do
      publish.call

      expect(mails.size).to eq 4
    end
  end

  it 'marks the announcement as read when the recipient loads the logo' do
    johns_email = AccountService::Email.find_by!(address: 'john.smith1@example.com')
    visit = Stub.request(
      :news, :post, '/visits',
      body: {user_id: johns_email.user_id, announcement_id:}
    ).to_return Stub.json({})

    publish.call
    johns_mail = find_mail_to(johns_email.address)
    html = Nokogiri::HTML(johns_mail.html_part.decoded)
    logo = URI.parse(html.at_css('a[href*="/dashboard"] img')['src'])
    expect(visit).not_to have_been_requested

    get logo.request_uri

    expect(visit).to have_been_requested.once
    expect(response).to have_http_status(:see_other)
    expect(response.location).to include('/mailers/newsletter/logo-black-')
  end

  it 'sends email only once even on multiple send' do
    publish.call
    publish.call
    expect(mails.size).to eq 4
  end

  context 'with an archived user' do
    before do
      user = create(:'account_service/user', archived: true)
      user.emails.destroy_all
    end

    it 'excludes the archived user from the audience' do
      publish.call
      expect(mails.size).to eq 4

      api = restify_with_headers(notification_service_url).get.value!

      stats = api.rel(:mail_log_stats).get({news_id: announcement_id}).value!
      expect(stats['count']).to eq 4
      expect(stats['success_count']).to eq 4
      expect(stats['disabled_count']).to eq 0
      expect(stats['error_count']).to eq 0
    end
  end

  it 'includes a disable link' do
    publish.call

    expect(mails.size).to eq 4
    expect(conv_str(mail.html_part)).to include notification_disable_link_base
  end

  it 'sets text direction properly' do
    publish.call

    html = Nokogiri::HTML(mail.html_part.decoded)

    expect(html.at_css('h1[dir="auto"]').text).to eq('Test Title')
    expect(html.at_css('div[dir="auto"]').text).to include('Click on', 'to learn more')
  end

  describe 'enrollment constraint' do
    context 'only sending to users who have been enrolled once' do
      before do
        Xikolo.config.announcements['require_enrollment'] = true
      end

      it 'only sends emails to users who enrolled to at least one course' do
        publish.call

        expect(mails.size).to eq 3
        expect(mails.flat_map(&:to)).not_to include 'kevin.cool@example.com'
      end
    end

    context 'for platforms without the constraint' do
      it 'sends emails to all users, whether they have enrollments or not' do
        publish.call

        expect(mails.size).to eq 4
        expect(mails.flat_map(&:to)).to include 'kevin.cool@example.com'
      end
    end
  end

  context 'with translations' do
    let(:user_kevin_language) { 'de' }

    it 'translates email\'s subject' do
      publish.call

      english_mail = mails.find {|m| m.to[0].eql? 'tom@example.com' }
      german_mail = mails.find {|m| m.to[0].eql? 'kevin.cool@example.com' }

      expect(english_mail.subject).to include 'Test Title'
      expect(german_mail.subject).to include 'Test Titel'
    end

    it 'translates disable links' do
      publish.call

      english_mail = mails.find {|m| m.to[0].eql? 'tom@example.com' }
      expect(conv_str(english_mail.html_part)).to include 'You are receiving this newsletter because you are subscribed to news from Xikolo.'
      expect(conv_str(english_mail.html_part)).to include 'Unsubscribe from this newsletter', 'Unsubscribe from all emails'

      german_mail = mails.find {|m| m.to[0].eql? 'kevin.cool@example.com' }
      expect(conv_str(german_mail.html_part)).to include 'Du erhältst diesen Newsletter, weil du Neuigkeiten von Xikolo abonniert hast.'
      expect(conv_str(german_mail.html_part)).to include 'Diesen Newsletter abbestellen', 'Alle E-Mails abbestellen'
    end
  end

  it 'updates the mail log so that progress can be checked in the frontend' do
    publish.call

    api = restify_with_headers(notification_service_url).get.value!

    stats = api.rel(:mail_log_stats).get({news_id: announcement_id}).value!
    expect(stats['count']).to eq 4
    expect(stats['success_count']).to eq 4
    expect(stats['disabled_count']).to eq 0
    expect(stats['error_count']).to eq 0
  end

  context 'as test mail' do
    let(:message) { super().merge test: true }

    context 'without an explicit test receiver' do
      let(:author_email) { 'adam@example.org' }

      it 'sends mail only to author' do
        publish.call

        expect(mails.flat_map(&:to)).to eq(['adam@example.org'])
        expect(conv_str(mail.html_part)).to include 'This is a test message, only you received this!'
      end
    end

    context 'with explicit test receiver' do
      let(:other_user) { create(:'account_service/user', display_name: 'Robert Receiver', primary_email_address: 'robert@example.org') }
      let(:message) { super().merge receiver_id: other_user.id }

      it 'sends a mail only to the defined test receiver' do
        publish.call

        expect(mails.flat_map(&:to)).to eq(['robert@example.org'])
        expect(conv_str(mail.html_part)).to include 'This is a test message, only you received this!'
      end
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
      Xikolo.config.site_name = 'XiMOOCs'
      Xikolo.config.mailsender = 'foo@bar.com'
      publish.call
    end

    it 'labels the linked logo with the configured site name' do
      html = Nokogiri::HTML(mail.html_part.decoded)

      expect(html.at_css('a[href*="/dashboard"] img')['alt']).to eq('XiMOOCs')
    end

    it 'sends from the configured email address' do
      expect(mail.from).to eq(['foo@bar.com'])
    end
  end
end
