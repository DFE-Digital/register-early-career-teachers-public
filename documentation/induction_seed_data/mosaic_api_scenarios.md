# Mosaic induction scenarios

> [!NOTE]
>
> The sandbox environment does not connect to the Teacher Records Service (TRS). It uses a dummy service to
> replicate the TRS API and preserve state. This is not visible outside the induction API.
>
> When testing in Sandbox, you can use any date as the date of birth. The sandbox environment does not
> validate the date of birth against teacher data.
>
> To test how your service handles a teacher not being found, use the TRN `9999999`. The API returns the same
> response as it would when no matching teacher is found.


| TRN | Description | Expectation | Currently claimed by |
| ---- | ---- | ---- | ---- |
| 9101000 - 9101249 | New ECT for provider-led training | ECT can be claimed | none |
| 9102000 - 9102249 | New ECT for school-led training | ECT can be claimed | none |
| 9103000 - 9103249 | Previously released ECT | ECT can be claimed | none |
| 9104000 - 9104249 | ECT with ongoing provider-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9105000 - 9105249 | ECT with ongoing school-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9106000 - 9106249 | ECT with ongoing induction | ECT can be released | Golden Leaf Teaching School Hub |
| 9107000 - 9107249 | ECT with ongoing induction with another appropriate body | ECT cannot be claimed | Umber Teaching School Hub |
| 9108000 - 9108249 | ECT who has passed induction | ECT cannot be claimed | none |
| 9109000 - 9109249 | ECT who has failed induction | ECT cannot be claimed | none |
| 9110000 - 9110249 | Teacher without QTS | ECT cannot begin induction | none |
| 9111000 - 9111249 | Teacher exempt from induction | ECT cannot begin induction | none |
| 9112000 - 9112249 | Teacher prohibited from teaching | ECT cannot begin induction | none |
| 9113000 - 9113249 | ECT ongoing induction | ECT can be released and claimed | Golden Leaf Teaching School Hub |
