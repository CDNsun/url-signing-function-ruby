# frozen_string_literal: true

require "digest/md5"

module CDNsun
  class UrlSigner
    def initialize(cdn_domain, url_signing_key, scheme = "https")
      unless cdn_domain.is_a?(String) && cdn_domain.ascii_only? &&
             cdn_domain.match?(/\A[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*\.?\z/)
        raise ArgumentError, "invalid CDN domain"
      end
      unless url_signing_key.is_a?(String) && !url_signing_key.empty?
        raise ArgumentError, "invalid URL Signing Key"
      end
      raise ArgumentError, "invalid URL scheme" unless %w[http HTTP https HTTPS].include?(scheme)

      @origin = "#{scheme.downcase}://#{cdn_domain}"
      @url_signing_key = url_signing_key.b
    end

    alias inspect to_s

    def sign_url(path, expires: nil, ip: nil, encode_path: false)
      @origin + sign(path, expires, ip, encode_path, false)
    end

    def sign_path(path, expires: nil, ip: nil, encode_path: false)
      sign(path, expires, ip, encode_path, false)
    end

    def sign_hls_url(path, expires: nil, ip: nil, encode_path: false)
      @origin + sign(path, expires, ip, encode_path, true)
    end

    def sign_hls_path(path, expires: nil, ip: nil, encode_path: false)
      sign(path, expires, ip, encode_path, true)
    end

    private

    def valid_ipv4?(ip)
      return false unless ip.is_a?(String) && ip.ascii_only?

      octets = ip.split(".", -1)
      octets.length == 4 && octets.all? { |part| part.match?(/\A(?:0|[1-9][0-9]{0,2})\z/) && part.to_i <= 255 }
    end

    def decoded(value)
      value.b.gsub(/%[0-9a-fA-F]{2}/) { |escape| escape[1, 2].hex.chr }
    end

    def check_query(query)
      query.split("&").each do |pair|
        name = decoded(pair.partition("=").first).downcase(:ascii)
        raise ArgumentError, "reserved URL signing parameter" if %w[secure expires ip].include?(name)
      end
    end

    def prepare_path(file, encode_path)
      if file.empty? || file.end_with?("/") || file.include?("//") || file.match?(/\A[a-zA-Z][a-zA-Z0-9+.-]*:/)
        raise ArgumentError, "expected a file path"
      end
      unless encode_path || file.match?(%r{\A(?:[a-zA-Z0-9._~!$&'()*+,;=:@/-]|%[0-9a-fA-F]{2})+\z})
        raise ArgumentError, "invalid encoded file path"
      end

      segments = file.delete_prefix("/").split("/")
      segments.map! do |segment|
        value = encode_path ? segment : decoded(segment)
        raise ArgumentError, "invalid file path segment" if value == "." || value == ".."

        encode_path ? segment.b.gsub(/[^a-zA-Z0-9._~-]/) { |byte| format("%%%02X", byte.ord) } : segment
      end
      "/" + segments.join("/")
    end

    def sign(path, expires, ip, encode_path, hls)
      unless expires.nil? || (expires.is_a?(Integer) && expires.positive?)
        raise ArgumentError, "expiration must be a positive UNIX timestamp"
      end
      raise ArgumentError, "invalid IPv4 address" unless ip.nil? || valid_ipv4?(ip)
      raise ArgumentError, "encode_path must be a boolean" unless encode_path.equal?(true) || encode_path.equal?(false)
      raise ArgumentError, "expected a file path" unless path.is_a?(String)

      file = path.dup.force_encoding(Encoding::UTF_8)
      raise ArgumentError, "invalid UTF-8 file path" unless file.valid_encoding?

      query = fragment = ""
      unless encode_path
        file, hash, anchor = file.partition("#")
        fragment = hash + anchor
        file, question, params = file.partition("?")
        check_query(params)
        query = question + params
      end

      file = prepare_path(file, encode_path)
      signed_path = hls ? file.rpartition("/").first : file
      signed_path = "/" if signed_path.empty?
      data = expires.to_s + signed_path + @url_signing_key + ip.to_s
      token = Digest::MD5.base64digest(data).tr("+/", "-_").delete("=")
      auth = "secure=#{token}"
      auth += "&expires=#{expires}" if expires
      auth += "&ip=#{ip}" if ip

      return "/#{auth}#{file}#{query}#{fragment}" if hls

      query = "?" if query.empty?
      query += "&" unless query == "?" || query.end_with?("&")
      file + query + auth + fragment
    end
  end
end
