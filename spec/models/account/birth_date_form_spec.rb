# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Account::BirthDateForm, type: :model do
  subject(:form) { described_class.new(user:, **attributes) }

  let(:user) { create(:'account_service/user', born_at: nil) }
  let(:attributes) { {born_at: '1990-05-17'} }

  describe '#save' do
    it 'stores the date of birth' do
      expect(form.save).to be true
      expect(user.reload.born_at.to_date).to eq Date.new(1990, 5, 17)
    end

    it 'records no guardian consent' do
      form.save

      expect(user.reload.guardian_consent_at).to be_nil
    end

    context 'without a date' do
      let(:attributes) { {born_at: ''} }

      it 'stores nothing' do
        expect(form.save).to be false
        expect(form.errors[:born_at]).to be_present
        expect(user.reload.born_at).to be_nil
      end
    end

    context 'when the user is underage' do
      let(:born_at) { 12.years.ago.to_date }
      let(:attributes) { {born_at: born_at.iso8601, guardian_consent: 'true'} }

      it 'stores the date of birth and the guardian consent' do
        form.save

        user.reload
        expect(user.born_at.to_date).to eq born_at
        expect(user.guardian_consent_at).to be_within(1.minute).of(Time.zone.now)
      end

      context 'without the guardian consent' do
        let(:attributes) { {born_at: born_at.iso8601, guardian_consent: 'false'} }

        it 'stores nothing' do
          expect(form.save).to be false
          expect(form.errors[:guardian_consent]).to be_present
          expect(user.reload.born_at).to be_nil
        end
      end
    end
  end

  describe 'without attributes' do
    subject(:form) { described_class.new(user:) }

    let(:user) { create(:'account_service/user', born_at: Date.new(2014, 3, 4), guardian_consent_at: 2.days.ago) }

    it 'starts from the user\'s current values' do
      expect(form.born_at).to eq Date.new(2014, 3, 4)
      expect(form.guardian_consent).to be true
    end
  end
end
