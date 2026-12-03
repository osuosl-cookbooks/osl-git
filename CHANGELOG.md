osl-git CHANGELOG
=================
This file is used to list changes made in each version of the
osl-git cookbook.

2.1.0 (2026-12-03)
------------------
- Add resources to serve read-only git over git:// and HTTP(S)

2.0.0 (2026-12-02)
------------------
- Move to git cookbook 13 and its git_client resource

1.13.6 (2026-09-21)
-------------------
- chef 19 update

1.13.5 (2026-05-11)
-------------------
- Pin git cookbook to 12.x and switch to cinc_infra

1.13.4 (2026-01-08)
-------------------
- Debian 13 Integration

1.13.3 (2025-08-08)
-------------------
- Add support for AlmaLinux 10

1.13.2 (2024-11-22)
-------------------
- Remove repos for git-lfs on AlmaLinux 9 and above

1.13.1 (2024-07-31)
-------------------
- Add support for Ubuntu

1.13.0 (2024-07-16)
-------------------
- Remove support for CentOS 7

1.12.1 (2024-06-13)
-------------------
- Added almalinux 9

1.12.0 (2024-05-03)
-------------------
- Add revision property to osl_gitlfs

1.11.0 (2024-03-21)
-------------------
- Fix idempotency issues with git_credentials resource

1.10.2 (2023-08-16)
-------------------
- Add support for Debian 12

1.10.1 (2023-03-21)
-------------------
- Add AlmaLinux 8 support

1.10.0 (2022-08-26)
-------------------
- Migrate base::gitlfs to this cookbook

1.9.1 (2021-11-23)
------------------
- Ensure git lfs is properly installed in a repo

1.9.0 (2021-09-02)
------------------
- Run git lfs pull command as specified user

1.8.0 (2021-06-14)
------------------
- Enable Selinux Enforcing

1.7.0 (2021-06-11)
------------------
- Chef 17 Fixes

1.6.0 (2021-04-08)
------------------
- Update Chef dependency to >= 16

1.5.0 (2020-09-14)
------------------
- Add user, group, and timeout properties to osl_gitlfs resource

1.4.0 (2020-09-02)
------------------
- Chef 16 update

1.3.1 (2020-08-11)
------------------
- Centos 8 update

1.3.0 (2020-08-04)
------------------
- Add recipe to install git from IUS repo

1.2.1 (2020-07-07)
------------------
- Update osl_gitlfs to be idempotent

1.2.0 (2020-07-01)
------------------
- Chef 15 Fixes

1.1.0 (2020-06-15)
------------------
- osl_gitlfs custom resource

1.0.4 (2020-06-02)
------------------
- Remove comment from git credential template

1.0.3 (2019-12-23)
------------------
- Chef 14 post-migration fixes

1.0.2 (2019-01-15)
------------------
- Add group parameter to git_credential resource

1.0.1 (2018-12-05)
------------------
- Use lazy eval for params that default to attributes

1.0.0 (2018-11-01)
------------------
- Create git_credentials resource for git credential helper store

0.1.0
-----
- Initial release of osl-git

