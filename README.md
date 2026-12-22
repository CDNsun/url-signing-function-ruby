# CDNsun URL Signing for Ruby

A Ruby library for signing CDNsun URLs and paths.

## Requirements

Ruby 3.3 or later with Bundler.

## Installation

Clone this repository next to your application and add this line to your application's `Gemfile`:

```ruby
gem "cdnsun-url-signing", path: "../url-signing-function-ruby"
```

Run `bundle install` in your application's directory.

## Configuration

Pass your CDN domain without a scheme or path and your URL Signing Key to `CDNsun::UrlSigner.new`. The examples read the key from `CDNSUN_URL_SIGNING_KEY`. The scheme defaults to `https`. Pass `"http"` as the third argument to use HTTP.

## Usage

Call `sign_url` or `sign_hls_url` for a full URL, or `sign_path` or `sign_hls_path` for a path. Pass a file path and optional keyword arguments: `expires` (a positive UNIX timestamp in seconds), `ip` (an IPv4 address) or `encode_path` (set to `true` for a raw UTF-8 path instead of an already encoded path).

### Sign a URL

```ruby
require "cdnsun-url-signing"

signer = CDNsun::UrlSigner.new("cdn.mycompany.com", ENV.fetch("CDNSUN_URL_SIGNING_KEY"))
puts signer.sign_url("/images/photo.jpg")
```

### Sign a URL with expiration

```ruby
puts signer.sign_url("/images/photo.jpg", expires: 2524647600)
```

### Sign an HLS URL

```ruby
puts signer.sign_hls_url("/streams/live/playlist.m3u8")
```

### Sign an HLS URL with expiration

```ruby
puts signer.sign_hls_url("/streams/live/playlist.m3u8", expires: 2524647600)
```

## Error handling

The signer raises `ArgumentError` if the configuration, path or options are invalid.

## Documentation

[CDNsun URL Signing](https://cdnsun.com/knowledgebase/cdn-static/setting-a-url-signing-protect-your-cdn-content)
