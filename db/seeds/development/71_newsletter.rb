# frozen_string_literal: true

image = Xikolo::S3.bucket_for(:news).object('news/seeds/mascot.png')
Rails.root.join('db/seeds/development/71_newsletter/mascot.png').open('rb') do |file|
  image.put(body: file, acl: 'public-read', content_type: 'image/png')
end

NewsService::News.find_or_create_by!(id: '00000001-4300-4444-9999-000000000010') do |news|
  news.author_id = '00000001-3100-4444-9999-000000000002'
  news.publish_at = Time.zone.now
  news.translations.build(
    locale: 'en',
    title: 'Newsletter image preview',
    text: <<~MARKDOWN
      ![](#{image.storage_uri})

      Explore our **latest courses** and find something new to learn.
    MARKDOWN
  )
end
