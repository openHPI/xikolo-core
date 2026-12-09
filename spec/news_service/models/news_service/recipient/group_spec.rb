# frozen_string_literal: true

require 'spec_helper'

describe NewsService::Recipient::Group, type: :model do
  subject(:recipient) { described_class.new(group.name, message) }

  let(:group) { create(:'account_service/group') }
  let(:message) { create(:'news_service/message') }

  describe '#each' do
    it 'returns an enumerator' do
      expect(recipient.each).to be_an(Enumerator)
    end

    it 'yields each of the group members' do
      members = create_list(:'account_service/user', 4)
      members.each {|member| create(:'account_service/membership', group:, user: member) }

      expect(recipient.each.pluck('id')).to match_array(members.map(&:id))
    end

    it 'follows the account service pagination links' do
      user_ids = AccountService::User.insert_all!(
        Array.new(1001) { {full_name: 'Group member', confirmed: true} },
        returning: %w[id]
      ).rows.flatten
      AccountService::Membership.insert_all!(user_ids.map {|id| {user_id: id, group_id: group.id} })

      expect(recipient.each.pluck('id')).to match_array(user_ids)
    end
  end
end
