require 'securerandom'
require 'pwqgen/wordlist'
require 'pwqgen/pwned_passwords'

# Public: Pwqgen is a Ruby implementation of passwdqc's pwqgen password
# generator.
#
# Examples
#
#   Pwqgen.generate
#   # => "Unrest3Male!trout"
#
#   Pwqgen.new.generate
#   # => "Obese6Perish6viola"
#
# 	Pwqgen::Generator.new.generate
# 	# => "Crime2Behave=growth"
#
# 	Pwqgen::Generator.new.generate 4
# 	# => "Caesar-Madam7draft8choose"
#
module Pwqgen

	# Public: Returns a random generated password string.
	#
	# length      - number of words used to create the passphrase.
	# check_pwned - if true, only return a passphrase that is absent from the
	#               Pwned Passwords corpus. Requires network access.
	#
	# Example
	#
	# 	Pwqgen.generate 2
	# 	# => "Loyal8atomic"
	#
	# 	Pwqgen.generate
	# 	# => "Gate*Abound&hull"
	#
	# Returns a password string.
	#
	# Raises the same errors as Generator#generate when check_pwned is true.
	def self.generate(length = 3, check_pwned: false)
		self::Generator.new.generate length, check_pwned: check_pwned
	end

	def self.new
		self::Generator.new
	end

	class Generator
		# Public: Raised when every candidate passphrase was found in a breach.
		class PwnedError < StandardError; end

		MAX_PWNED_ATTEMPTS = 10
		DEFAULT_SEPARATORS = "-_!$&*+=23456789".chars.freeze

		def initialize(separators = DEFAULT_SEPARATORS)
			@separators = separators
		end

		# Public: Returns a random generated password string.
		#
		# length      - number of words used to create the passphrase.
		# check_pwned - if true, only return a passphrase that is absent from the
		#               Pwned Passwords corpus. Requires network access.
		#
		# Example
		#
		# 	generate 2
		# 	# => "Loyal8atomic"
		#
		# 	generate
		# 	# => "Gate*Abound&hull"
		#
		# Returns a password string.
		#
		# When check_pwned is true, raises PwnedPasswords::LookupError if the check
		# could not be completed, or PwnedError if no unbreached passphrase was
		# found in MAX_PWNED_ATTEMPTS attempts (likely only when length is 1).
		def generate(length = 3, check_pwned: false)
			return random_passphrase(length) unless check_pwned

			MAX_PWNED_ATTEMPTS.times do
				password = random_passphrase(length)
				return password unless PwnedPasswords.pwned?(password)
			end
			raise PwnedError, "No unbreached passphrase found in #{MAX_PWNED_ATTEMPTS} attempts; try a longer length"
		end

		private

		def random_passphrase(length)
			output = []
			(1..length).each do |i|
				word = WORDLIST[SecureRandom.random_number(WORDLIST.length)]
				word = word.capitalize if SecureRandom.random_number(2).odd?
				output << word
				output << @separators[SecureRandom.random_number(@separators.length)] unless i == length
			end
			output.join
		end
	end
end
