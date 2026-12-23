require 'spec_helper'

describe Pwqgen::PwnedPasswords do
	# SHA-1("password") = 5BAA6 1E4C9B93F3F0682250B6CF8331B7EE68FD8
	let(:suffix) { "1E4C9B93F3F0682250B6CF8331B7EE68FD8" }
	let(:other) { "0018A45C4D1DEF81644B54AB7F969B88D65:3" }
	let(:http) { instance_double(Net::HTTP) }

	def stub_response(klass, code, body = "")
		response = klass.new("1.1", code, "")
		allow(response).to receive(:body).and_return(body)
		allow(Net::HTTP).to receive(:start).and_yield(http)
		allow(http).to receive(:request) { |request| @request = request; response }
	end

	it "should return the breach count of a breached password" do
		stub_response(Net::HTTPOK, "200", "#{other}\r\n#{suffix}:42\r\n")
		expect(described_class.count("password")).to eq(42)
		expect(described_class.pwned?("password")).to be true
	end

	it "should not flag a password that is absent from the range" do
		stub_response(Net::HTTPOK, "200", "#{other}\r\n")
		expect(described_class.pwned?("password")).to be false
	end

	it "should ignore padding entries, which have a count of 0" do
		stub_response(Net::HTTPOK, "200", "#{suffix}:0\r\n")
		expect(described_class.pwned?("password")).to be false
	end

	it "should only send the first 5 characters of the hash, over TLS" do
		stub_response(Net::HTTPOK, "200", other)
		described_class.count("password")
		expect(@request.uri.to_s).to eq("https://api.pwnedpasswords.com/range/5BAA6")
		expect(@request["Add-Padding"]).to eq("true")
		expect(@request.body).to be_nil
		expect(Net::HTTP).to have_received(:start)
			.with("api.pwnedpasswords.com", 443, any_args, hash_including(use_ssl: true))
	end

	it "should honour the proxy configured for https" do
		stub_response(Net::HTTPOK, "200", other)
		allow_any_instance_of(URI::HTTPS).to receive(:find_proxy).and_return(URI("http://me:p%40ss@proxy.test:8080"))
		described_class.count("password")
		expect(Net::HTTP).to have_received(:start)
			.with("api.pwnedpasswords.com", 443, "proxy.test", 8080, "me", "p@ss", hash_including(use_ssl: true))
	end

	it "should raise LookupError on an HTTP error" do
		stub_response(Net::HTTPServiceUnavailable, "503")
		expect { described_class.count("password") }.to raise_error(described_class::LookupError, /503/)
	end

	[SocketError, Errno::ECONNREFUSED, Net::OpenTimeout, Net::ReadTimeout, OpenSSL::SSL::SSLError, EOFError].each do |error|
		it "should raise LookupError on #{error}" do
			allow(Net::HTTP).to receive(:start).and_raise(error)
			expect { described_class.count("password") }.to raise_error(described_class::LookupError)
		end
	end
end

describe Pwqgen::Generator, "#generate with check_pwned" do
	let(:checker) { Pwqgen::PwnedPasswords }

	it "should not query the service by default" do
		expect(checker).not_to receive(:pwned?)
		Pwqgen.generate
	end

	it "should regenerate until a passphrase is not breached" do
		seen = []
		allow(checker).to receive(:pwned?) { |password| seen << password; seen.length < 3 }
		expect(Pwqgen.generate(3, check_pwned: true)).to eq(seen.last)
		expect(seen.length).to eq(3)
	end

	it "should give up after a bounded number of attempts" do
		allow(checker).to receive(:pwned?).and_return(true)
		expect { subject.generate(1, check_pwned: true) }.to raise_error(described_class::PwnedError)
		expect(checker).to have_received(:pwned?).exactly(described_class::MAX_PWNED_ATTEMPTS).times
	end

	it "should not return an unchecked passphrase when the lookup fails" do
		allow(checker).to receive(:pwned?).and_raise(checker::LookupError)
		expect { subject.generate(3, check_pwned: true) }.to raise_error(checker::LookupError)
	end
end
