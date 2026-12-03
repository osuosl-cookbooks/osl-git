require_relative 'spec_helper'

describe 'osl-git-test::osl_git_daemon' do
  ALL_PLATFORMS.each do |p|
    context "#{p[:platform]} #{p[:version]}" do
      if ALL_DEBIAN.include?(p)
        it 'raises on non-AlmaLinux platforms' do
          runner = ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_daemon)))
          expect { runner.converge(described_recipe) }.to raise_error(/osl_git_daemon is AlmaLinux only/)
        end
        next
      end

      cached(:chef_run) { ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_daemon))).converge(described_recipe) }

      it 'converges successfully' do
        expect { chef_run }.to_not raise_error
      end
      it { is_expected.to include_recipe('osl-selinux') }
      it { is_expected.to install_package('git-daemon') }
      it do
        is_expected.to create_osl_systemd_unit_drop_in('osl-git-daemon-service').with(
          unit_name: 'git@.service',
          content: {
            'Service' => {
              'ExecStart' => [
                '',
                '-/usr/libexec/git-core/git-daemon --base-path=/var/lib/git --base-path-relaxed --user-path ' \
                '--syslog --inetd --verbose --timeout=3600 --init-timeout=10',
              ],
              'Environment' => %w(GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0=*),
            },
          }
        )
      end
      it do
        is_expected.to create_osl_systemd_unit_drop_in('osl-git-daemon-socket').with(
          unit_name: 'git.socket',
          content: { 'Socket' => { 'MaxConnections' => 50, 'MaxConnectionsPerSource' => 3 } }
        )
      end
      it { is_expected.to enable_service('git.socket') }
      it { is_expected.to start_service('git.socket') }
      it do
        expect(chef_run.service('git.socket')).to \
          subscribe_to('osl_systemd_unit_drop_in[osl-git-daemon-socket]').on(:restart).delayed
      end
      it { is_expected.to accept_osl_firewall_port('git') }
      it { is_expected.to set_selinux_boolean('git_system_enable_homedirs').with(value: 'on', persistent: true) }
      it { is_expected.to manage_selinux_fcontext('/home/[^/]+/git(/.*)?').with(secontext: 'git_sys_content_t') }
      it { is_expected.to_not manage_selinux_fcontext('/srv/git(/.*)?') }
    end
  end
end

describe 'osl-git-test::osl_git_daemon_custom' do
  [ALMA_10, ALMA_9, ALMA_8].each do |p|
    context "#{p[:platform]} #{p[:version]}" do
      cached(:chef_run) { ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_daemon))).converge(described_recipe) }

      it do
        is_expected.to create_osl_systemd_unit_drop_in('osl-git-daemon-service').with(
          content: hash_including(
            'Service' => hash_including(
              'ExecStart' => [
                '',
                '-/usr/libexec/git-core/git-daemon --base-path=/srv/git --user-path=public_git --export-all ' \
                '--inetd --timeout=600 --init-timeout=5',
              ]
            )
          )
        )
      end
      it do
        is_expected.to create_osl_systemd_unit_drop_in('osl-git-daemon-socket').with(
          content: { 'Socket' => { 'MaxConnections' => 20, 'MaxConnectionsPerSource' => 7 } }
        )
      end
    end
  end
end

describe 'osl-git-test::osl_git_daemon_no_user_path' do
  [ALMA_10, ALMA_9, ALMA_8].each do |p|
    context "#{p[:platform]} #{p[:version]}" do
      cached(:chef_run) { ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_daemon))).converge(described_recipe) }

      it do
        is_expected.to create_osl_systemd_unit_drop_in('osl-git-daemon-service').with(
          content: hash_including(
            'Service' => hash_including(
              'ExecStart' => [
                '',
                '-/usr/libexec/git-core/git-daemon --base-path=/var/lib/git --base-path-relaxed --syslog --inetd ' \
                '--verbose --timeout=3600 --init-timeout=10',
              ]
            )
          )
        )
      end
      it { is_expected.to_not set_selinux_boolean('git_system_enable_homedirs') }
      it { is_expected.to_not manage_selinux_fcontext('/home/[^/]+/git(/.*)?') }
    end
  end
end

describe 'osl-git-test::osl_git_daemon' do
  context 'without the osl-firewall cookbook' do
    it 'raises and names the missing cookbook' do
      allow_any_instance_of(Chef::CookbookCollection).to receive(:key?).and_call_original
      allow_any_instance_of(Chef::CookbookCollection).to receive(:key?).with('osl-firewall').and_return(false)
      runner = ChefSpec::SoloRunner.new(ALMA_9.merge(step_into: %w(osl_git_daemon)))
      expect { runner.converge(described_recipe) }.to raise_error(/needs the osl-firewall cookbook/)
    end
  end
end
