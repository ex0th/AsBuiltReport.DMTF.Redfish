# Security Policy

## Reporting Security Issues

**Please do not report security vulnerabilities through public GitHub issues, discussions, or pull requests.**

Use a [private vulnerability report](https://github.com/ex0th/AsBuiltReport.DMTF.Redfish/security/advisories/new) instead. If the form is not available, contact the maintainer [@ex0th](https://github.com/ex0th) without publishing details.

Please include as much of the following as you can:

  * The type of issue (e.g., code injection, credential exposure, or privilege escalation)
  * Full paths of source file(s) related to the issue, with branch or commit
  * Any special configuration required to reproduce the issue
  * Step-by-step instructions to reproduce the issue
  * Impact of the issue, including how an attacker might exploit it

This is a prototype maintained in spare time, so there is no guaranteed response time. Fixes are made for the latest version only.

## Security Best Practices

  * Use an account with read access to the management controller only
  * Set `SkipCertificateCheck` to `false` where the controllers have trusted certificates. With the default, the identity of the controller is not verified before the password is sent
  * Review generated reports before sharing them: they contain serial numbers, IP and MAC addresses and the user names of the management controller
  * Never attach unedited reports or Redfish captures of real environments to an issue
