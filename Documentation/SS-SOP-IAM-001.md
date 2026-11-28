# SaulsSelects | Employee identity lifecycle SOP

**Policy ID:** SS-SOP-IAM-001 • Version 1.0 • Simulated environment

## Purpose and scope
Manage employee identities in the isolated SaulsSelects AD environment. No real employee, external application, or HR system is connected.

## Joiner
Verify the authorized HR request, employee ID and role. Create a disabled account, assign the approved role and shared group, verify assignments, then enable the account and require a password change. Document all outcomes. Review incomplete accounts before enabling.

## Mover
Require an approved department transfer ticket. Record existing access, remove old role membership, grant the new role, update attributes and OU, verify and record. Disable and investigate partially changed accounts if the operation fails.

## Leaver
Validate the identity and ticket. Capture pre-change evidence, disable sign-in, revoke direct role memberships, move to Disabled Users OU, verify and record. Existing sessions and external resources require separate revocation procedures. Do not delete employee records solely because of inactivity.

## Bulk operations
Validate data and review exclusions, verify HR approval independently, and revalidate identity and eligibility before executing. A valid ticket format is not proof of authorization. In this lab, approval is simulated. Stop on three consecutive failures. Log unprocessed accounts.

## Recovery
Investigate failures using logs and pre-change evidence. Attempt to restore removed groups and OU where appropriate while keeping the identity disabled. Require authorized review before re-enabling. Never automatically restore sign-in to a terminated account.

## Governance
Review inactive and never-used identities and group membership periodically. Limit access based on job requirements. Keep identity evidence restricted, and publish only synthetic examples. Protect logs and records against unauthorized modification. The local CSV reports here are educational evidence, not tamper-resistant production audit storage.
