# frozen_string_literal: true

require 'spec_helper'

describe 'Item User Grade: Show', type: :request do
  subject(:resource) do
    restify_with_headers(course_service.item_user_grade_url(item_id: item.id, user_id:)).get.value!
  end

  let(:user_id) { create(:'account_service/user').id }

  context 'a homework' do
    let!(:item) { create(:'course_service/item', :homework) }

    context 'when the user has not yet submitted anything' do
      it 'responds with 404 Not Found' do
        expect { resource }.to raise_error(Restify::NotFound)
      end
    end

    context 'when there are results for the user' do
      before { create(:'course_service/result', item:, user_id:, dpoints: 30) }

      it { is_expected.to respond_with :ok }
      it { is_expected.to eq('points' => 3.0) }
    end
  end

  context 'a bonus exercise' do
    let!(:item) { create(:'course_service/item', :bonus) }

    context 'when the user has not yet submitted anything' do
      it 'responds with 404 Not Found' do
        expect { resource }.to raise_error(Restify::NotFound)
      end
    end

    context 'when there are results for the user' do
      before { create(:'course_service/result', item:, user_id:, dpoints: 30) }

      it { is_expected.to respond_with :ok }
      it { is_expected.to eq('points' => 3.0) }
    end
  end
end
