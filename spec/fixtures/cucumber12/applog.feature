Feature: AppLog multiline evidence
  Scenario: Report ordinary messages with structured evidence
    Given QA AppLog reports multiline json evidence
    And QA AppLog reports multiline file evidence
    And QA AppLog reports multiline combined evidence
