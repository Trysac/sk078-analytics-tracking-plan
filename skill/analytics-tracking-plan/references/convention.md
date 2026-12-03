# Naming convention

- Lowercase snake_case, `object_action`: the noun first, then a past-tense or neutral verb.
- At least two segments: `sign_up`, `invoice_paid`, `page_view`.
- No camelCase, no spaces, no hyphens, no digits-only segments.
- One name per behaviour: pick `sign_up`, never also `SignUp` or `signup`.
- Properties are snake_case too, with one type per property across all events.
- Mark personal data properties (email, phone, names, address) in the plan before sending them.
