# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_proxy_settings_file resource' do
  cached(:chef_run) do
    solo_runner(step_into: ['foreman_proxy_settings_file']).converge('test::unit_proxy_settings_file')
  end

  it 'renders the module template' do
    expect(chef_run).to create_template('/etc/foreman-proxy/settings.d/dns.yml')
  end

  it 'can protect standalone settings without declaring a service' do
    run = solo_runner(step_into: ['foreman_proxy_settings_file']).converge_block do
      foreman_proxy_settings_file 'dhcp' do
        sensitive true
        action :disable
      end
    end
    expect(run).to create_template('/etc/foreman-proxy/settings.d/dhcp.yml').with(sensitive: true)
    expect(run).not_to restart_service('foreman-proxy')
  end
end
