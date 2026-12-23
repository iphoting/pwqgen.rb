# pwqgen.rb

![GitHub Action Tests](https://github.com/iphoting/pwqgen.rb/actions/workflows/test.yml/badge.svg) [![Gem Version](https://badge.fury.io/rb/pwqgen.rb.svg)](https://badge.fury.io/rb/pwqgen.rb)

pwqgen.rb is a Ruby implementation of passwdqc's pwqgen, a random pronouncable password generator.

## Installation

```
gem install pwqgen.rb
```

## Usage

### CLI
You can generate a random password from the command line.
```
$ pwqgen.rb --help
Generate a random pronouncable passphrase.

Usage:
  pwqgen.rb [--check-pwned] [LENGTH]
  pwqgen.rb [-h | --help]
  pwqgen.rb [-v | --version]

Arguments:
  LENGTH          Number of words in the passphrase. [default: 3]

Options:
  -p, --check-pwned  only output a passphrase not found in known breaches
                     (queries api.pwnedpasswords.com; the passphrase is not sent)
  -h, --help         show this help message and exit
  -v, --version      show version and exit
```

Use `--check-pwned` to reject any passphrase found in the [Pwned Passwords](https://haveibeenpwned.com/Passwords) breach corpus:
```
$ pwqgen.rb --check-pwned
```
This is off by default as it needs network access. Only the first 5 characters of the passphrase's SHA-1 hash are sent, never the passphrase itself. If the check cannot be completed, no passphrase is printed and the exit status is non-zero.

### Ruby App
You can `require` it within your app:
```
require 'rubygems'
require 'pwqgen'

p Pwqgen.generate             # => "Image&Both-action"
p Pwqgen.generate 5           # => "Alaska_Union9Calf=domain&ever"

pgen = Pwqgen.new             # => #<Pwqgen::Generator:0x9f6ec40 ...>
p pgen.generate               # => "String5Rebel+horse"
p pgen.generate 2             # => "Easily2desist"

# Only return a passphrase that is absent from known breaches (needs network).
# Raises Pwqgen::PwnedPasswords::LookupError if the check cannot be completed, or
# Pwqgen::Generator::PwnedError if 10 attempts in a row were all breached.
p Pwqgen.generate(3, check_pwned: true)

Pwqgen::PwnedPasswords.pwned? "password"   # => true
```

## Contributing

1. Fork it
2. Create your feature branch (`git checkout -b feature/my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin feature/my-new-feature`)
5. Create new Pull Request

## Related

- A web-based demonstration is available on [here](https://pwqgen.iphoting.com/). ([Source](https://github.com/iphoting/pwqgen-web)).
- Original C Implementation, <http://www.openwall.com/passwdqc/>.

## Credits

- Original Design and C implementation from <http://www.openwall.com/passwdqc/> by Solar Designer.

