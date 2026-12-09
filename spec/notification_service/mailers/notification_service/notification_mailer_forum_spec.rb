# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NotificationService::NotificationMailer, type: :mailer do
  subject(:mail) { described_class.notification(receiver, key, payload) }

  let(:receiver) do
    NotificationService::Resources::Receiver.new({
      'id' => SecureRandom.uuid,
      'email' => 'learner@example.org',
      'language' => 'en',
    })
  end
  let(:forum_url) { 'https://xikolo.de/pinboard/example' }
  let(:html) { Nokogiri::HTML(mail.html_part.decoded) }
  let(:post_payload) do
    {
      timestamp: Time.zone.now,
      user_name: 'Learner',
      thread_title: 'Course question',
      course_name: 'Example course',
      text: 'A **forum** message.',
      html: '<p>A <strong>forum</strong> message.</p>',
      link: forum_url,
    }
  end

  before do
    allow(Xikolo.config).to receive(:track_mails).and_return(true)
  end

  shared_examples 'the shared forum email design' do
    it 'renders the forum link and shared footer without the newsletter banner' do
      action_link = html.at_css("a[href^='#{forum_url}?']")
      expect(action_link['href']).to include('tracking_user=')
      expect(html.at_css('img[src*="logo-white"]')).to be_present
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
      expect(mail.text_part.decoded).to be_present
    end
  end

  context 'with a new thread' do
    let(:key) { 'pinboard.new_thread' }
    let(:payload) { post_payload }

    it_behaves_like 'the shared forum email design'

    it 'renders the linked title and formatted forum content' do
      expect(html.at_css('h1 a').text).to eq('Course question')
      expect(html.at_css('p strong').text).to eq('forum')
      expect(mail.text_part.decoded).to match(/A \*\*forum\s*\*\* message\./)
    end
  end

  context 'with a reply to the recipient’s topic' do
    let(:key) { 'pinboard.new_post' }
    let(:payload) { post_payload.merge(topic_author_id: receiver.id) }

    it_behaves_like 'the shared forum email design'

    it 'includes the best-reply hint in both parts' do
      expect(html.text).to include('please mark it as best reply')
      expect(mail.text_part.decoded).to include('please mark it as best reply')
    end
  end

  context 'with a blocked item' do
    let(:key) { 'pinboard.blocked_item' }
    let(:payload) { {item_url: forum_url} }

    it_behaves_like 'the shared forum email design'

    it 'preserves the moderation request and review URL' do
      expect(html.text).to include('an item was automatically blocked')
      expect(mail.text_part.decoded).to include(forum_url)
    end
  end
end
