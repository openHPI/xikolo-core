# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Faqs', type: :request do
  let(:channel) { create(:'course_service/channel') }
  let(:user) { create(:'account_service/user', :admin) }
  let(:valid_params) do
    {
      faq: {
        question_de: 'Frage?',
        question_en: 'Question?',
        answer_de: 'Antwort',
        answer_en: 'Answer',
      },
    }
  end

  before do
    sign_in(user:)
  end

  describe 'GET /admin/channels/:channel_id/faqs' do
    it 'renders the new and existing FAQ forms for a channel identified by code' do
      faq = create(:faq, channel:)

      get admin_channel_faqs_path(channel.code)

      expect(response).to have_http_status(:ok)
      page = response.parsed_body
      new_form = page.at_css('form[data-testid="faq-entry-new"]')
      expect(new_form['action']).to eq(admin_channel_faqs_path(channel))
      expect(new_form.at_css('input[name="faq[question_en]"]')).to be_present

      edit_form = page.at_css("form[data-testid='faq-entry-#{faq.id}']")
      expect(edit_form['action']).to eq(admin_channel_faq_path(channel, faq))
      expect(edit_form.at_css('input[name="_method"]')['value']).to eq('patch')
      expect(edit_form.at_css('input[name="faq[question_en]"]')['value']).to eq(faq.question_en)
    end
  end

  describe 'POST /admin/channels/:channel_id/faqs' do
    let(:request) { post "/admin/channels/#{channel.id}/faqs", params: }

    context 'with valid params' do
      let(:params) { valid_params }

      it 'creates the FAQ and redirects back to the channel faq edit page' do
        expect { request }.to change(Faq, :count).by(1)

        expect(request).to redirect_to(admin_channel_faqs_path(channel))

        faq = Faq.last
        expect(faq.channel_id).to eq channel.id
        expect(faq.question_translations).to eq('de' => 'Frage?', 'en' => 'Question?')
        expect(faq.answer_translations).to eq('de' => 'Antwort', 'en' => 'Answer')
      end
    end

    context 'with a missing answer translation' do
      let(:params) { {faq: valid_params[:faq].except(:answer_en)} }

      it 'renders the channel edit page again without creating an FAQ' do
        expect { request }.not_to change(Faq, :count)
        expect(response).to have_http_status(:unprocessable_content)
        form = response.parsed_body.at_css('form[data-testid="faq-entry-new"]')
        expect(form.at_css('input[name="faq[question_en]"]')['value']).to eq('Question?')
      end
    end
  end

  describe 'PATCH /admin/channels/:channel_id/faqs/:id' do
    let!(:faq) { create(:faq, channel:) }
    # Existing clients may submit the short (base62) form of the FAQ id.
    let(:faq_short_id) { UUID4(faq.id).to_s(format: :base62) }
    let(:patch_params) do
      valid_params.merge(
        faq: valid_params[:faq].merge(
          question_de: 'Neue Frage?',
          question_en: 'Next Question?'
        )
      )
    end

    it 'updates the translations of the FAQ without changing the FAQ count' do
      expect {
        patch "/admin/channels/#{channel.id}/faqs/#{faq_short_id}", params: patch_params
      }.not_to change(Faq, :count)

      faq.reload
      expect(faq.question_translations).to eq('de' => 'Neue Frage?', 'en' => 'Next Question?')
      expect(faq.answer_translations).to eq('de' => 'Antwort', 'en' => 'Answer')
      expect(faq.channel_id).to eq channel.id
      expect(response).to be_a_redirect
    end

    it 'works with the full UUID as well' do
      patch "/admin/channels/#{channel.id}/faqs/#{faq.id}", params: patch_params

      expect(faq.reload.question_translations).to eq('de' => 'Neue Frage?', 'en' => 'Next Question?')
      expect(response).to be_a_redirect
    end

    it 'keeps the submitted values in the failed FAQ form' do
      patch admin_channel_faq_path(channel, faq), params: {faq: patch_params[:faq].merge(answer_en: '')}

      expect(response).to have_http_status(:unprocessable_content)
      expect(faq.reload.question_en).to eq('Question?')

      form = response.parsed_body.at_css("details[open] form[data-testid='faq-entry-#{faq.id}']")
      expect(form.at_css('input[name="faq[question_en]"]')['value']).to eq('Next Question?')
      expect(form.at_css('textarea[name="faq[answer_en]"]').text.strip).to be_empty
    end

    it 'does not touch FAQs of other channels' do
      other_channel = create(:'course_service/channel')
      other_faq = create(:faq, channel: other_channel)

      expect {
        patch "/admin/channels/#{channel.id}/faqs/#{other_faq.id}", params: patch_params
      }.to raise_error(Status::NotFound)
      expect(other_faq.reload.question_translations['en']).to eq 'Question?'
    end
  end

  describe 'DELETE /admin/channels/:channel_id/faqs/:id' do
    let!(:faq) { create(:faq, channel:) }
    let(:faq_short_id) { UUID4(faq.id).to_s(format: :base62) }

    it 'destroys the FAQ (count reduced by one) and redirects back' do
      expect {
        delete "/admin/channels/#{channel.id}/faqs/#{faq_short_id}"
      }.to change(Faq, :count).by(-1)

      expect(response).to be_a_redirect
    end
  end

  it 'denies access for non-admin users' do
    sign_in(user: create(:'account_service/user'))

    post "/admin/channels/#{channel.id}/faqs", params: valid_params

    expect(response).to redirect_to root_url
    expect(Faq.count).to eq 0
  end
end
