# frozen_string_literal: true

require 'spec_helper'

describe NewsService::FilterByConsents, type: :model do
  subject(:filtered) { described_class.new(recipient, required_consents) }

  let(:required_consents) { [] }
  let(:message) { create(:'news_service/message', consents: required_consents) }
  let(:first_treatment) { create(:'account_service/treatment') }
  let(:second_treatment) { create(:'account_service/treatment') }

  shared_context 'with required consents' do
    let(:required_consents) { [first_treatment.group.name, second_treatment.group.name] }
  end

  describe 'for a user' do
    let(:user) { create(:'account_service/user') }
    let(:recipient) { NewsService::Recipient::User.new(user.id) }

    it 'yields the user without required consents' do
      expect(filtered.each.pluck('id')).to eq([user.id])
    end

    context 'with required consents' do
      include_context 'with required consents'

      before { create(:'account_service/consent', treatment: first_treatment, user:) }

      it 'excludes a user who only agreed to one treatment' do
        expect(filtered.each.to_a).to be_empty
      end

      it 'includes a user who agreed to both treatments' do
        create(:'account_service/consent', treatment: second_treatment, user:)

        expect(filtered.each.pluck('id')).to eq([user.id])
      end
    end
  end

  describe 'for a group' do
    let(:group) { create(:'account_service/group') }
    let(:users) { create_list(:'account_service/user', 4) }
    let(:recipient) { NewsService::Recipient::Group.new(group.name, message) }

    before do
      users.each {|user| create(:'account_service/membership', group:, user:) }
    end

    it 'yields all members without required consents' do
      expect(filtered.each.pluck('id')).to match_array(users.map(&:id))
    end

    context 'with required consents' do
      include_context 'with required consents'

      it 'yields only members who agreed to both treatments' do
        [users.first, users.second, users.last].each do |user|
          create(:'account_service/consent', treatment: first_treatment, user:)
        end
        [users.first, users.last].each do |user|
          create(:'account_service/consent', treatment: second_treatment, user:)
        end

        expect(filtered.each.pluck('id')).to contain_exactly(users.first.id, users.last.id)
      end
    end
  end
end
