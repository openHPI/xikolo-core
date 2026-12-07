# frozen_string_literal: true

require 'spec_helper'

describe Voucher::ProductTypes::Reactivation do
  subject(:reactivation) { described_class.new(course, user) }

  let(:course) { create(:course, :self_paced, :offers_reactivation) }
  let(:user) { create(:'account_service/user') }

  describe '#claim!' do
    subject(:claim) { reactivation.claim! }

    before { create(:'account_service/group', name: course.students_group_name) }

    it "reactivates the user's course enrollment" do
      claim

      expect(course.enrollments.find_by!(user_id: user.id)).to be_reactivated
    end

    context 'with a running reactivation' do
      before { create(:enrollment, :reactivated, course:, user_id: user.id) }

      it 'raises an error' do
        expect { claim }.to raise_error(Restify::UnprocessableEntity) do |error|
          expect(error.errors).to include('submission_date' => 'running')
        end
      end
    end
  end
end
