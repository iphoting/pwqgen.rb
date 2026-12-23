#!/usr/bin/env ruby

require 'pwqgen/version'
require 'pwqgen'
require 'docopt'

filename = File.basename(__FILE__)

doc = <<DOCOPT
Generate a random pronouncable passphrase.

Usage:
  #{filename} [--check-pwned] [LENGTH]
  #{filename} [-h | --help]
  #{filename} [-v | --version]

Arguments:
  LENGTH          Number of words in the passphrase. [default: 3]

Options:
  -p, --check-pwned  only output a passphrase not found in known breaches
                     (queries api.pwnedpasswords.com; the passphrase is not sent)
  -h, --help         show this help message and exit
  -v, --version      show version and exit

DOCOPT

begin
  options = Docopt::docopt(doc, :version => Pwqgen::VERSION)

  length = options['LENGTH'].to_s.match?(/\A[+-]?\d+?(\.\d+)?\Z/) ? options['LENGTH'].to_i : 3
  puts Pwqgen.generate(length, check_pwned: options['--check-pwned'])
rescue Docopt::Exit => e
  puts e.message
rescue Pwqgen::PwnedPasswords::LookupError, Pwqgen::Generator::PwnedError => e
  abort "#{filename}: #{e.message}"
end
