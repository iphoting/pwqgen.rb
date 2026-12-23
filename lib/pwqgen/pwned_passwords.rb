require 'digest'
require 'net/http'
require 'openssl'
require 'uri'

module Pwqgen

	# Public: Checks passwords against the Have I Been Pwned "Pwned Passwords"
	# corpus.
	#
	# Uses the k-anonymity range API: only the first 5 characters of the
	# password's SHA-1 hash are sent. The password and its full hash never leave
	# this machine.
	#
	# Examples
	#
	#   Pwqgen::PwnedPasswords.pwned? "password"
	#   # => true
	#
	module PwnedPasswords
		RANGE_URL = "https://api.pwnedpasswords.com/range/".freeze
		TIMEOUT = 5 # seconds, for each of connect and read

		# Public: Raised when the lookup could not be completed, i.e. it is unknown
		# whether the password has been breached.
		class LookupError < StandardError; end

		# Public: Returns the number of times a password appears in known breaches.
		#
		# Raises LookupError if the service cannot be queried.
		def self.count(password)
			digest = Digest::SHA1.hexdigest(password).upcase
			prefix, suffix = digest[0, 5], digest[5..]

			fetch_range(prefix).each_line do |line|
				candidate, occurrences = line.strip.split(":")
				# Padding entries have a count of 0, which reads as "not found".
				return occurrences.to_i if candidate == suffix
			end
			0
		end

		# Public: Returns true if the password appears in known breaches.
		#
		# Raises LookupError if the service cannot be queried.
		def self.pwned?(password)
			count(password) > 0
		end

		def self.fetch_range(prefix)
			uri = URI(RANGE_URL + prefix)
			request = Net::HTTP::Get.new(uri)
			# Pads the response, so its size does not hint at the prefix requested.
			request["Add-Padding"] = "true"

			response = Net::HTTP.start(uri.host, uri.port, *proxy_for(uri), use_ssl: true,
				open_timeout: TIMEOUT, read_timeout: TIMEOUT) { |http| http.request(request) }
			unless response.is_a?(Net::HTTPOK)
				raise LookupError, "Pwned Passwords lookup failed: HTTP #{response.code}"
			end
			response.body
		rescue SystemCallError, SocketError, IOError, Timeout::Error, OpenSSL::SSL::SSLError,
			Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPClientException => e
			raise LookupError, "Pwned Passwords lookup failed: #{e.message}"
		end
		private_class_method :fetch_range

		# Net::HTTP on its own only honours http_proxy, even for https requests.
		def self.proxy_for(uri)
			proxy = uri.find_proxy
			return [nil] unless proxy

			credentials = [proxy.user, proxy.password].map { |v| v && URI.decode_www_form_component(v) }
			[proxy.hostname, proxy.port, *credentials]
		end
		private_class_method :proxy_for
	end
end
