# Mosaic induction scenarios

> [!NOTE]
>
> For sandbox testing any date can be used in place of an actual date-of-birth in the API endpoints as it is not validated
> against the teacher data.
>
> If you wish to test error handling when not finding a matching teacher, use the TRN 9999999 instead
> as the response is the same.


| TRN | Description | Expectation | Currently claimed by |
| ---- | ---- | ---- | ---- |
| 9101000 - 9101004 | New ECT for provider-led training | ECT can be claimed | none |
| 9102000 - 9102004 | New ECT for school-led training | ECT can be claimed | none |
| 9103000 - 9103004 | Previously released ECT | ECT can be claimed | none |
| 9104000 - 9104004 | ECT with ongoing provider-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9105000 - 9105004 | ECT with ongoing provider-led training | ECT ready to pass | Golden Leaf Teaching School Hub |
| 9106000 - 9106004 | ECT with ongoing induction | ECT can be released | Golden Leaf Teaching School Hub |
| 9107000 - 9107004 | ECT with ongoing induction with another appropriate body | ECT cannot be claimed | Umber Teaching School Hub |
| 9108000 - 9108004 | ECT who has passed induction | ECT cannot be claimed | none |
| 9109000 - 9109004 | ECT who has failed induction | ECT cannot be claimed | none |
| 9110000 - 9110004 | Teacher without QTS | ECT cannot begin induction | none |
| 9111000 - 9111004 | Teacher exempt from induction | ECT cannot begin induction | none |
| 9112000 - 9112004 | Teacher prohibited from teaching | ECT cannot begin induction | none |
| 9113000 - 9113004 | ECT ongoing induction | ECT can be released and claimed | Golden Leaf Teaching School Hub |
