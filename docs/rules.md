# Rules

The audit reads code as text; every rule is a heuristic.

## SK078-R01

**What:** a tracked event is absent from the plan. **Why:** unplanned events pollute dashboards. **Fix:** add the event to the plan or rename the call to an existing event. **Caveat:** names built dynamically (`track(name)`) are not seen.

## SK078-R02

**What:** the event name breaks the convention (`SignUp`, `signup`). **Why:** variants such as SignUp, sign_up and signup split one metric. **Fix:** rename to `object_action` snake_case. **Caveat:** only literal names are checked.

## SK078-R03

**What:** a property marked `required: true` is missing in a call of a planned event. **Why:** missing properties break segmentation. **Fix:** pass the property. **Caveat:** properties spread from a variable (`...props`) are invisible and may cause false positives.

## SK078-R04

**What:** a literal value has a type different from the plan (`plan: 5` where the plan says string). **Why:** mixed types break aggregation. **Fix:** convert the value or fix the plan. **Caveat:** only string, integer, float and boolean literals are typed; variables are skipped; `number` accepts integers and floats.

## SK078-R05

**What:** a planned event is never emitted (severity warning). **Why:** obsolete entries mislead analysts. **Fix:** remove the event from the plan or emit it. **Caveat:** events emitted from files outside `--src` or by dynamic names look unused.

## SK078-R06

**What:** a property whose name looks like personal data (email, phone, first_name, last_name, full_name, address, ip, ssn, dob, birthdate, passport, password, credit_card, card_number; camelCase is split) is not marked `pii: true` (severity warning). **Why:** personal data needs a named owner and a decision. **Fix:** remove it, or mark it `pii: true` in the plan. **Caveat:** name based; the tool does not judge consent or legal basis.
