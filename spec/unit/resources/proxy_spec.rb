# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_proxy resource' do
  include_context 'common_stubs'

  cached(:chef_run) do
    solo_runner(step_into: ['foreman_proxy']) do |node|
      node.normal['network'] = {
        'interfaces' => {
          'eth0' => {
            'addresses' => {
              '10.0.0.2' => {
                'netmask' => '255.255.255.0',
                'broadcast' => '10.0.0.255',
              },
            },
            'routes' => [{ 'src' => '10.0.0.2', 'destination' => '10.0.0.0/24' }],
          },
        },
      }
    end.converge('test::unit_proxy')
  end

  it 'configures the smart proxy' do
    expect(chef_run).to create_foreman_repo('foreman-proxy-repository')
    expect(chef_run).to install_package('foreman-proxy')
    expect(chef_run).to install_package(%w(pxelinux syslinux-common))
    expect(chef_run).to create_tftp_server('foreman-proxy').with(
      directory: '/var/lib/tftpboot',
      directory_owner: 'foreman-proxy',
      directory_group: 'foreman-proxy'
    )

    expect(chef_run).to create_group('foreman-proxy')
    expect(chef_run).to create_user('foreman-proxy')

    expect(chef_run).to create_directory('/etc/foreman-proxy')
    expect(chef_run).to create_directory('/etc/foreman-proxy/settings.d')
    expect(chef_run).to create_template('/etc/foreman-proxy/settings.yml')

    expect(chef_run).to enable_service('foreman-proxy')
    expect(chef_run).to start_service('foreman-proxy')
  end

  it 'renders managed proxy modules' do
    expect(chef_run).to disable_foreman_proxy_settings_file('bmc')
    expect(chef_run).to enable_foreman_proxy_settings_file('dhcp')
    expect(chef_run).to enable_foreman_proxy_settings_file('dns')
    expect(chef_run).to enable_foreman_proxy_settings_file('tftp')
    expect(chef_run).to disable_foreman_proxy_settings_file('puppet')
    expect(chef_run).to disable_foreman_proxy_settings_file('puppetca')
    expect(chef_run).to disable_foreman_proxy_settings_file('realm')
    expect(chef_run).to disable_foreman_proxy_settings_file('templates')
    expect(chef_run).to enable_foreman_proxy_settings_file('chef')
  end

  { 'ubuntu' => '22.04', 'debian' => '12' }.each do |platform, version|
    it "manages a custom configuration tree and schedules delayed restarts on #{platform}" do
      run = solo_runner(platform: platform, version: version, step_into: %w(foreman_proxy foreman_proxy_settings_file)).converge_block do
        foreman_proxy 'custom' do
          config_path '/srv/proxy'
          group 'proxy-group'
          service_name 'custom-proxy'
          register false
          dhcp(managed: false, key_name: 'omapi', key_secret: 'example')
          dns(managed: false)
        end
      end

      main = run.template('/srv/proxy/settings.yml')
      expect(main.variables[:proxy][:settings_directory]).to eq('/srv/proxy/settings.d')
      expect(main).to notify('service[custom-proxy]').to(:restart).delayed
      expect(run).to create_template('/srv/proxy/settings.yml').with(owner: 'root', group: 'proxy-group', mode: '0640')
      %w(bmc dhcp dns puppet puppetca realm tftp templates chef).each do |mod|
        path = "/srv/proxy/settings.d/#{mod}.yml"
        expect(run).to create_template(path).with(owner: 'root', group: 'proxy-group', mode: '0640', sensitive: mod == 'dhcp')
        expect(run).not_to create_template("/etc/foreman-proxy/settings.d/#{mod}.yml")
        expect(run.foreman_proxy_settings_file(mod)).to notify('service[custom-proxy]').to(:restart).delayed
      end
    end
  end
end
