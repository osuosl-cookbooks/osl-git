#
# Cookbook:: osl-git-test
# Recipe:: git_server
#
# Copyright:: 2026, Oregon State University
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

node.default['osl-apache']['listen'] = %w(80 443)

include_recipe 'osl-git'
include_recipe 'osl-apache'

# The git-daemon package owns /var/lib/git, so it must install before the directory is chowned.
osl_git_daemon 'default'

# Repos are owned by a committer so the daemon's and Apache's ownership override is exercised.
user 'gituser' do
  manage_home true
end

directory '/home/gituser' do
  mode '0711'
end

directory '/var/lib/git' do
  owner 'gituser'
  mode '0755'
end

directory '/home/gituser/git' do
  owner 'gituser'
  mode '0755'
end

{
  '/var/lib/git/exported.git' => true,
  '/var/lib/git/hidden.git' => false,
  '/home/gituser/git/mine.git' => true,
}.each do |repo, export|
  execute "git init #{repo}" do
    command "git init --bare #{repo} && git -C #{repo} update-server-info"
    user 'gituser'
    creates repo
  end

  # An empty repo can't be cloned usefully, so seed one commit through a scratch clone.
  execute "seed #{repo}" do
    command <<~CMD
      d=$(mktemp -d) && git clone -q #{repo} $d && cd $d &&
      git -c user.name=t -c user.email=t@example.org commit -q --allow-empty -m seed &&
      git push -q origin HEAD && git -C #{repo} update-server-info && rm -rf $d
    CMD
    user 'gituser'
    not_if { ::Dir.exist?("#{repo}/refs/heads") && !::Dir.empty?("#{repo}/refs/heads") }
  end

  file "#{repo}/git-daemon-export-ok" do
    owner 'gituser'
    action export ? :create : :delete
  end
end

append_if_no_line '/etc/hosts' do
  path '/etc/hosts'
  line '127.0.0.1 git.example.org'
end

openssl_x509_certificate '/etc/pki/tls/certs/git.example.org.pem' do
  common_name 'git.example.org'
  key_file '/etc/pki/tls/private/git.example.org.key'
  org 'OSL'
  country 'US'
end

directory '/var/www/git.example.org/.well-known/acme-challenge' do
  recursive true
end

file '/var/www/git.example.org/.well-known/acme-challenge/test' do
  content "ok\n"
end

directory '/var/www/plain.example.org'

append_if_no_line '/etc/hosts plain' do
  path '/etc/hosts'
  line '127.0.0.1 plain.example.org'
end

apache_app 'plain.example.org' do
  directory '/var/www/plain.example.org'
end

osl_git_http_backend 'git.example.org' do
  user_repos true
end

apache_app 'git.example.org' do
  directory '/var/www/git.example.org'
  ssl_enable true
  cert_file '/etc/pki/tls/certs/git.example.org.pem'
  cert_key '/etc/pki/tls/private/git.example.org.key'
  directive_http ['Include /etc/httpd/sites-available/git.example.org_git_http_backend.conf']
  directive_https ['Include /etc/httpd/sites-available/git.example.org_git_http_backend.conf']
end
