# frozen_string_literal: true

require 'spec_helper'
require 'csv'

Rails.application.load_tasks if Rake::Task.tasks.empty?

describe 'batch enrollment rake task' do
  context 'users_csv:get_users' do
    subject(:task) { Rake::Task['users_csv:get_users'].invoke }

    let!(:known_email) { create(:'account_service/email', address: 'kevin.cool@example.com') }

    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('CSV', nil).and_return('spec/fixtures/files/batch_test_mails.csv')
    end

    it 'takes csv file containing users email addresses and returns csv file with email addresses and user ids' do
      task
      expect(CSV.open('/tmp/users.csv').read).to eq [['User ID', 'Email'], [known_email.user_id, known_email.address]]
    end
  end
end
