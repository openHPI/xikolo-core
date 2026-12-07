# frozen_string_literal: true

require 'spec_helper'
require 'middleware/news_tracker'

require 'rack'

describe Middleware::NewsTracker do
  subject(:middleware) { described_class.new rack_app }

  let(:rack_app) { ->(_env) { [200, {'Content-Type' => 'text/plain'}, ['OK']] } }

  describe '#call' do
    subject(:response) { middleware.call env }

    let(:env) { Rack::MockRequest.env_for("https://example.de#{query}") }

    context 'without tracking parameters' do
      let(:query) { '' }

      it { is_expected.to eq [200, {'Content-Type' => 'text/plain'}, ['OK']] }
    end

    context 'with tracking parameters' do
      let(:query) { "?tracking_type=news&tracking_user=#{user_id}&tracking_id=#{announcement_id}" }

      context 'that are invalid' do
        let(:user_id) { 'abc' }
        let(:announcement_id) { 'def' }

        it { is_expected.to eq [200, {'Content-Type' => 'text/plain'}, ['OK']] }

        it 'does not try to mark the announcement as read' do
          expect { response }.not_to change(NewsService::ReadState, :count)
        end
      end

      context 'that are valid' do
        let(:user_id) { create(:'account_service/user').id }
        let(:news) { create(:'news_service/news', :global, :published) }
        let(:announcement_id) { news.id }

        it { is_expected.to eq [200, {'Content-Type' => 'text/plain'}, ['OK']] }

        it 'marks the announcement as read' do
          expect { response }.to change { news.read_states.exists?(user_id:) }.from(false).to(true)
        end
      end
    end
  end
end
