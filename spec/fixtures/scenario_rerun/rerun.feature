Feature: Reopen and rerun an exact clearing case

  Scenario: Open a normal case
    This scenario has no Examples table.
    Given the rerun probe records "ordinary"

  Scenario Template: Process <case>
    Each row is a separate execution.
    Given the rerun probe records "<case>"
    Then the rerun probe sees "<Expected Message>"

    Examples: Short responses
      | case  | Expected Message |
      | alpha | Accepted         |
      | beta  | Queued           |

    Examples: Long responses
      | case  | Expected Message                                                    |
      | gamma | Clearing cannot continue until the settlement window reopens.       |
