# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_smartproxy resource' do
  let(:api) { double('smart proxy API') }
  let(:client) { double('API client') }
  let(:proxy) { { 'id' => 12, 'name' => 'proxy.example', 'url' => 'https://proxy.example:8443' } }

  before do
    stub_const('ApipieBindings', Module.new) unless defined?(ApipieBindings)
    stub_const('ApipieBindings::API', Class.new)
    allow(ApipieBindings::API).to receive(:new).and_return(client)
    allow(client).to receive(:resource).with(:smart_proxies).and_return(api)
  end

  def converge_proxy(operation = :create, name: 'proxy.example', **options)
    solo_runner(step_into: ['foreman_smartproxy']).converge_block do
      foreman_smartproxy name do
        base_url 'https://foreman.example'
        effective_user 'admin'
        consumer_key 'key'
        consumer_secret 'secret'
        url 'https://proxy.example:8443'
        options.each { |key, value| public_send(key, value) }
        action operation
      end
    end
  end

  def search(results)
    expect(api).to receive(:call).with(:index, search: 'name="proxy.example"').and_return('results' => results)
  end

  it 'creates an absent registration' do
    search([])
    expect(api).to receive(:call).with(:create, smart_proxy: proxy.slice('name', 'url'))
    expect(converge_proxy).to install_chef_gem('apipie-bindings')
  end

  it 'updates only the exact match' do
    search([proxy.merge('name' => 'other', 'id' => 1), proxy.merge('url' => 'https://old')])
    expect(api).to receive(:call).with(:update, id: 12, smart_proxy: { url: proxy['url'] })
    converge_proxy
  end

  it 'quotes names with spaces, backslashes and quotes for removal' do
    name = 'a\\b "c"'
    expect(api).to receive(:call).with(:index, search: 'name="a\\\\b \"c\""').and_return('results' => [proxy.merge('name' => name)])
    expect(api).to receive(:call).with(:destroy, id: 12)
    converge_proxy(:remove, name: name)
  end

  %i(create remove).each do |operation|
    it "rejects ambiguous names before #{operation}" do
      search([proxy, proxy.merge('id' => 13)])
      expect { converge_proxy(operation) }.to raise_error(RuntimeError, /Ambiguous smart proxy/)
    end
  end

  it 'refuses a partial result set' do
    expect(api).to receive(:call).with(:index, search: 'name="proxy.example"').and_return('results' => [proxy], 'subtotal' => 2)
    expect { converge_proxy }.to raise_error(RuntimeError, /Incomplete/)
  end

  it 'verifies with the provided CA and leaves an up-to-date registration alone' do
    search([proxy])
    expect(ApipieBindings::API).to receive(:new).with(hash_including(oauth: hash_including(options: {})), { verify_ssl: OpenSSL::SSL::VERIFY_PEER, ssl_ca_file: '/custom.pem' }).and_return(client)
    converge_proxy(ca_file: '/custom.pem')
  end

  it 'rejects plain HTTP when verification was requested' do
    expect { converge_proxy(base_url: 'http://foreman.example', verify_ssl: true) }.to raise_error(ArgumentError, /HTTPS/)
  end

  it 'requires verified HTTPS by default' do
    search([proxy])
    expect(ApipieBindings::API).to receive(:new).with(anything, { verify_ssl: OpenSSL::SSL::VERIFY_PEER }).and_return(client)
    converge_proxy
  end

  it 'warns on an explicit opt-out' do
    search([proxy])
    allow(Chef::Log).to receive(:warn).and_call_original
    expect(Chef::Log).to receive(:warn).with(/Foreman API certificate verification is disabled/)
    expect(ApipieBindings::API).to receive(:new).with(anything, { verify_ssl: OpenSSL::SSL::VERIFY_NONE }).and_return(client)
    converge_proxy(verify_ssl: false)
  end
end
