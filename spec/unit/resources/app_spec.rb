# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'foreman_app resource' do
  include_context 'common_stubs'

  cached(:chef_run) do
    solo_runner(step_into: ['foreman_app']) do |node|
      node.normal['postgresql'] = { 'password' => { 'postgres' => 'toor' } }
    end.converge('test::unit_app')
  end

  it 'configures the foreman application' do
    expect(chef_run).to create_foreman_repo('foreman-repository')
    expect(chef_run).to install_package('foreman')
    expect(chef_run).to install_package('foreman-postgresql')

    expect(chef_run).to install_apache2_install('default')
    expect(chef_run).to install_package('libapache2-mod-passenger')

    expect(chef_run).to create_user('foreman')

    expect(chef_run).to create_directory('/etc/foreman')
    expect(chef_run).to create_template('/etc/foreman/settings.yaml')
    expect(chef_run).to create_template('/etc/foreman/database.yml')
    expect(chef_run).to create_template('/etc/default/foreman')

    expect(chef_run).to create_directory('/etc/apache2/05-foreman.d')
    expect(chef_run).to create_template('/etc/apache2/mods-available/passenger_extra.conf')
    expect(chef_run).to enable_apache2_module('rewrite')
    expect(chef_run).to enable_apache2_module('passenger')
    expect(chef_run).to enable_apache2_module('ssl')

    expect(chef_run).to create_template('/etc/apache2/sites-available/foreman.conf')
    expect(chef_run).to enable_apache2_site('foreman.conf')

    expect(chef_run).to enable_apache2_service('default')
    expect(chef_run).to start_apache2_service('default')
  end

  def rendered_yaml(run, filename)
    resource = run.template("/etc/foreman/#{filename}")
    context = Object.new
    resource.variables.each { |key, value| context.instance_variable_set("@#{key}", value) }
    source = File.read(File.expand_path("../../../templates/default/#{resource.source}", __dir__))
    ERB.new(source, trim_mode: '-').result(context.instance_eval { binding })
  end

  it 'protects both configuration files and retains production by default' do
    %w(settings.yaml database.yml).each do |filename|
      expect(chef_run).to create_template("/etc/foreman/#{filename}").with(owner: 'root', group: 'foreman', mode: '0640', sensitive: true)
    end
    expect(YAML.safe_load(rendered_yaml(chef_run, 'database.yml')).keys).to eq(%w(development test production))
  end

  %w(staging development test).each do |rails_env|
    it "round-trips credentials and uses #{rails_env} for all database tasks" do
      credential = "foo: # \"value\" \\ path\nline"
      run = solo_runner(step_into: %w(foreman_app foreman_rake)).converge_block do
        foreman_app 'default' do
          environment rails_env
          manage_hostname false
          ssl_enabled false
          database(install: false, host: 'false', username: '', password: credential, port: 5432, pool: 9)
          settings(oauth_consumer_secret: credential, authentication: false, websockets_encrypt: false)
          ssl(cert_file: '/cert path/file #1')
          initial_location 'London'
        end
      end

      yaml = rendered_yaml(run, 'database.yml')
      expect(YAML.parse(yaml).root.children.each_slice(2).count { |key, _| key.value == rails_env }).to eq(1)
      db = YAML.safe_load(yaml).fetch(rails_env)
      expect(db).to include('host' => 'false', 'username' => '', 'password' => credential, 'port' => 5432, 'pool' => 9)
      expect(db).not_to have_key('ssl_mode')

      settings = YAML.safe_load(rendered_yaml(run, 'settings.yaml'), permitted_classes: [Symbol])
      expect(settings).to include(oauth_consumer_secret: credential, login: false, websockets_encrypt: 'off', ssl_certificate: '/cert path/file #1')
      %w(db:migrate db:seed apipie:cache).each do |task|
        expect(run.execute("foreman-rake-#{task}").environment).to include('RAILS_ENV' => rails_env, 'HOME' => '/usr/share/foreman')
      end
      expect(run.execute('foreman-rake-db:seed').environment).to include('SEED_LOCATION' => 'London')
    end
  end

  it 'uses an isolated SQLite file for staging' do
    run = solo_runner(step_into: ['foreman_app']).converge_block do
      foreman_app 'default' do
        environment 'staging'
        manage_hostname false
        manage_database false
        database(adapter: 'sqlite')
      end
    end
    expect(YAML.safe_load(rendered_yaml(run, 'database.yml')).fetch('staging')).to include('database' => 'db/staging.sqlite3', 'adapter' => 'sqlite3')
  end
end
