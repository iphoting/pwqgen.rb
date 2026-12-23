@announce-cmd
@posix
Feature: Password Generation

	In order to use a secure password for my login
	As an end user
	I want to get a strong randomly generated password

	Scenario: Generate a random password of default length
		When I run `pwqgen.rb`
		Then the output should match /^[A-Za-z]{3,9}([-_!$&*+=23456789][A-Za-z]{3,9}){2}$/

	Scenario: Generate a random password of length 2
		When I run `pwqgen.rb 2`
		Then the output should match /^[A-Za-z]{3,9}([-_!$&*+=23456789][A-Za-z]{3,9}){1}$/

	Scenario: Generate a random password of length 5
		When I run `pwqgen.rb 5`
		Then the output should match /^[A-Za-z]{3,9}([-_!$&*+=23456789][A-Za-z]{3,9}){4}$/

	Scenario Outline: Refuse to output an unchecked password when the breach check fails
		Given I set the environment variables to:
			| variable    | value              |
			| https_proxy | http://127.0.0.1:1 |
			| HTTPS_PROXY | http://127.0.0.1:1 |
			| no_proxy    |                    |
			| NO_PROXY    |                    |
		When I run `pwqgen.rb <args>`
		Then the exit status should be 1
		And the stdout should not contain anything
		And the stderr should contain "Pwned Passwords lookup failed: Failed to open TCP connection to 127.0.0.1:1"

		Examples:
			| args            |
			| --check-pwned   |
			| -p 4            |
