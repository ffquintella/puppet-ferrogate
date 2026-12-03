require 'spec_helper'

# NOTE: regent's embedded evaluator records a defined-type *declaration* and its
# parameters, but does not expand the define body into its inner resources.
# These specs therefore assert compilation under both runtimes; the rendered
# unit files are exercised indirectly through the class spec's
# `contain_ferrogate__instance` parameter assertions.
describe 'ferrogate::instance' do
  # `include ferrogate` already declares the real `cmis` instance, so probe
  # with a different title/command to avoid a duplicate declaration.
  let(:title) { 'probe' }

  context 'with podman (rootless Quadlet unit)' do
    let(:facts) do
      {
        ferrogate_container_runtime: 'podman',
        os: {
          family:  'RedHat',
          name:    'Rocky',
          release: { major: '9', full: '9.3' },
          selinux: { 'enabled' => true },
        },
      }
    end
    let(:pre_condition) { 'include ferrogate' }
    let(:params) do
      {
        command:  'probe',
        env_file: '/srv/application-config/ferrogate/cmis.env',
        volumes:  ['/srv/application-logs/ferrogate:/opt/ferrogate/logs'],
        ports:    ['8443:8443'],
        devices:  [],
      }
    end

    it { is_expected.to compile }

    it 'fronts the user unit with a system-level proxy unit managed as a service' do
      is_expected.to contain_file('/etc/systemd/system/ferrogate-probe.service')
        .with_content(%r{^User=ferrogate$})
        .with_content(%r{^ExecStart=/bin/sh -c 'exec /usr/bin/systemctl --user start --wait ferrogate-probe\.service'$})
        .with_content(%r{^ExecStop=/bin/sh -c 'exec /usr/bin/systemctl --user stop ferrogate-probe\.service'$})
      is_expected.to contain_service('ferrogate-probe').with(ensure: 'running', enable: true)
    end
  end

  context 'with docker (system unit)' do
    let(:facts) do
      {
        ferrogate_container_runtime: 'docker',
        os: {
          family:  'RedHat',
          name:    'Rocky',
          release: { major: '9', full: '9.3' },
          selinux: { 'enabled' => true },
        },
      }
    end
    let(:pre_condition) { "class { 'ferrogate': runtime => 'docker' }" }
    let(:params) do
      {
        command:  'probe',
        env_file: '/srv/application-config/ferrogate/cmis.env',
        volumes:  ['/srv/application-logs/ferrogate:/opt/ferrogate/logs'],
        ports:    ['8443:8443'],
        devices:  [],
      }
    end

    it { is_expected.to compile }
  end
end
