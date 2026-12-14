# ECT Manager induction scenarios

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
| 9001000 - 9001249 | New ECT for provider-led training | ECT can be claimed | none |
| 9002000 - 9002249 | New ECT for school-led training | ECT can be claimed | none |
| 9003000 - 9003249 | Previously released ECT | ECT can be claimed | none |
| 9004000 - 9004249 | ECT with ongoing provider-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9005000 - 9005249 | ECT with ongoing school-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9006000 - 9006249 | ECT with ongoing induction | ECT can be released | Golden Leaf Teaching School Hub |
| 9007000 - 9007249 | ECT with ongoing induction with another appropriate body | ECT cannot be claimed | Umber Teaching School Hub |
| 9008000 - 9008249 | ECT who has passed induction | ECT cannot be claimed | none |
| 9009000 - 9009249 | ECT who has failed induction | ECT cannot be claimed | none |
| 9010000 - 9010249 | Teacher without QTS | ECT cannot begin induction | none |
| 9011000 - 9011249 | Teacher exempt from induction | ECT cannot begin induction | none |
| 9012000 - 9012249 | Teacher prohibited from teaching | ECT cannot begin induction | none |
| 9013000 - 9013249 | ECT ongoing induction | ECT can be released and claimed | Golden Leaf Teaching School Hub |
