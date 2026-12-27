---
slug: uncertainty
topicSlug: section1-foundations
level: intermediate
title:
  en: Statistics & Uncertainty
  ar: الإحصاء وعدم اليقين
---
:::en
> [!IDEA] Level: intermediate · Section 1: Foundations & Structure. This lesson is one link in a chain: units, maths, then the atom itself.

## Poisson counting
Radioactive decay is random. $N$ counts carry $\sigma=\sqrt{N}$. Relative uncertainty $1/\sqrt{N}$: 100 counts = 10%, 10,000 counts = 1%.

## Propagation
Add relative uncertainties in quadrature for products/quotients; absolute for sums. Background subtraction adds variances, never subtracts them.
## Worked example
Gross 1250 counts, background 250: net 1000, $\sigma=\sqrt{1250+250}=39$, so $1000\pm39$.

> [!TRAP] Reporting 1000.0 counts: false precision loses practical marks.

## Check yourself
1. State the key relation and define every symbol with units.
2. Estimate the answer before calculating; compare orders of magnitude.
3. Name one exam situation where this idea earns marks.

> [!GOLD] Challenge: derive it, graph it, or find where it breaks. Gold answers show the reasoning, not just the number.
:::
:::ar
> [!فكرة] المستوى: intermediate · القسم الأول: الأساسيات والبنية. هذا الدرس حلقة في سلسلة: الوحدات، الرياضيات، ثم الذرة نفسها.

## عد بواسون
التفكك عشوائي. $N$ عد يحمل $\sigma=\sqrt{N}$ وعدم يقين نسبي $1/\sqrt{N}$.

## انتشار الخطأ
اجمع عدم اليقين النسبي تربيعيا للضرب والقسمة، والمطلق للجمع. طرح الخلفية يجمع التباينات.
## مثال محلول
إجمالي 1250 وخلفية 250: الصافي 1000 و$\sigma=39$ أي $1000\pm39$.

> [!فخ] كتابة 1000.0 عد: دقة زائفة تخسر علامات العملي.

## تحقق بنفسك
1. اذكر العلاقة الأساسية وعرف كل رمز مع وحدته.
2. قدر الجواب قبل الحساب وقارن رتب الحجم.
3. سم حالة امتحانية واحدة تكسب فيها هذه الفكرة علامات.

> [!ذهب] تحدي: اشتقها أو ارسمها أو جد أين تنكسر. إجابات الذهب تظهر الاستدلال لا الرقم فقط.
:::
