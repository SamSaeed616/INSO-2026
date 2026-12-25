CREATE SEQUENCE "public"."support_ticket_number_seq" INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 CACHE 1;--> statement-breakpoint
LOCK TABLE "support_tickets" IN ACCESS EXCLUSIVE MODE;--> statement-breakpoint
SELECT setval('public.support_ticket_number_seq', COALESCE(max(n), 1)::bigint, count(*) > 0)
FROM (
  SELECT substring("tracking_code" FROM '^INSO-([0-9]{1,19})$')::numeric AS n
  FROM "support_tickets"
) existing
WHERE n BETWEEN 1 AND 9223372036854775807;--> statement-breakpoint
ALTER TABLE "support_tickets" ALTER COLUMN "tracking_code" SET DEFAULT 'INSO-' || to_char(nextval('support_ticket_number_seq'), 'FM9999999999999990000');