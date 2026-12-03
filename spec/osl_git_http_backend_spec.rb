require_relative 'spec_helper'

describe 'osl-git-test::osl_git_http_backend' do
  ALL_PLATFORMS.each do |p|
    context "#{p[:platform]} #{p[:version]}" do
      if ALL_DEBIAN.include?(p)
        it 'raises on non-AlmaLinux platforms' do
          runner = ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_http_backend)))
          expect { runner.converge(described_recipe) }.to raise_error(/osl_git_http_backend is AlmaLinux only/)
        end
        next
      end

      cached(:chef_run) { ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_http_backend))).converge(described_recipe) }
      conf = '/etc/httpd/sites-available/git.example.org_git_http_backend.conf'

      it 'converges successfully' do
        expect { chef_run }.to_not raise_error
      end
      it { is_expected.to include_recipe('osl-selinux') }
      it { is_expected.to enable_apache2_module('cgid') }
      it { expect(chef_run.apache2_module('cgid')).to notify('apache2_service[osuosl]').to(:reload) }
      it { is_expected.to manage_selinux_fcontext('/var/lib/git(/.*)?').with(secontext: 'git_sys_content_t') }
      it { is_expected.to_not set_selinux_boolean('httpd_enable_homedirs') }
      it { is_expected.to_not set_selinux_boolean('httpd_read_user_content') }
      it { is_expected.to create_template(conf).with(cookbook: 'osl-git', source: 'git_http_backend.conf.erb') }
      it { expect(chef_run.template(conf)).to notify('apache2_service[osuosl]').to(:reload) }
      it { is_expected.to render_file(conf).with_content(%r{^SetEnvIf Request_URI "\^/" GIT_PROJECT_ROOT=/var/lib/git$}) }
      it { is_expected.to render_file(conf).with_content(/^SetEnv GIT_CONFIG_KEY_0 safe.directory$/) }
      it do
        is_expected.to render_file(conf).with_content(
          %r{^ScriptAliasMatch "\(\?x\)\^/\(\?:git/\)\?\(\.\*/\(HEAD\|info/refs\|objects/.*\|git-upload-pack\)\)\$" /usr/libexec/git-core/git-http-backend/\$1$}
        )
      end
      it { is_expected.to render_file(conf).with_content(/service=git-receive-pack/) }
      it { is_expected.to render_file(conf).with_content(/Require all denied/) }
      it { expect(ChefSpec::Renderer.new(chef_run, chef_run.template(conf)).content).to_not match(/^SetEnv\w* GIT_HTTP_EXPORT_ALL/) }
      it { expect(ChefSpec::Renderer.new(chef_run, chef_run.template(conf)).content).to_not match(%r{GIT_PROJECT_ROOT=/home}) }
    end
  end
end

describe 'osl-git-test::osl_git_http_backend_custom' do
  [ALMA_10, ALMA_9, ALMA_8].each do |p|
    context "#{p[:platform]} #{p[:version]}" do
      cached(:chef_run) { ChefSpec::SoloRunner.new(p.merge(step_into: %w(osl_git_http_backend))).converge(described_recipe) }
      conf = '/etc/httpd/sites-available/custom.conf'

      it { is_expected.to manage_selinux_fcontext('/srv/git(/.*)?').with(secontext: 'git_sys_content_t') }
      %w(httpd_enable_homedirs httpd_read_user_content).each do |b|
        it { is_expected.to set_selinux_boolean(b).with(value: 'on', persistent: true) }
      end
      it { is_expected.to manage_selinux_fcontext('/home/[^/]+/git(/.*)?').with(secontext: 'git_sys_content_t') }
      it { is_expected.to render_file(conf).with_content(%r{GIT_PROJECT_ROOT=/srv/git$}) }
      it { is_expected.to render_file(conf).with_content(%r{^SetEnvIf Request_URI "\^/~\(\[\^/\]\+\)/git/" GIT_PROJECT_ROOT=/home/\$1/git$}) }
      it { is_expected.to render_file(conf).with_content(%r{^ScriptAliasMatch "\(\?x\)\^/~\[\^/\]\+/git/}) }
    end
  end
end

describe 'osl-git-test::osl_git_http_backend' do
  context 'without the osl-apache cookbook' do
    it 'raises and names the missing cookbook' do
      allow_any_instance_of(Chef::CookbookCollection).to receive(:key?).and_call_original
      allow_any_instance_of(Chef::CookbookCollection).to receive(:key?).with('osl-apache').and_return(false)
      runner = ChefSpec::SoloRunner.new(ALMA_9.merge(step_into: %w(osl_git_http_backend)))
      expect { runner.converge(described_recipe) }.to raise_error(/needs the osl-apache cookbook/)
    end
  end
end
