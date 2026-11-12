

\# Local Marketplace – Database Design



\## 1. Database Platform



PostgreSQL managed through Supabase.



\## 2. Core Tables



\### profiles

\- id (UUID, references auth.users)

\- full\_name

\- phone

\- user\_type

\- created\_at

\- updated\_at



\### shops

\- id (UUID)

\- shop\_name

\- owner\_profile\_id

\- address

\- latitude

\- longitude

\- verification\_status

\- created\_at



\### shop\_members

\- id

\- shop\_id

\- profile\_id

\- role

\- is\_active



\### categories

\- id

\- category\_name

\- parent\_category\_id



\### products

\- id

\- category\_id

\- product\_name

\- brand

\- model\_number

\- description

\- specifications



\### inventory

\- id

\- shop\_id

\- product\_id

\- selling\_price

\- available\_quantity

\- reserved\_quantity

\- stock\_updated\_at

\- is\_active



A unique constraint must prevent duplicate active

inventory records for the same shop and product variant.



\### carts

\- id

\- customer\_id

\- status

\- created\_at



\### cart\_items

\- id

\- cart\_id

\- inventory\_id

\- quantity



\### orders

\- id

\- customer\_id

\- order\_number

\- total\_amount

\- order\_status

\- payment\_status

\- created\_at

\- updated\_at



\### order\_items

\- id

\- order\_id

\- inventory\_id

\- product\_name\_snapshot

\- unit\_price\_snapshot

\- quantity

\- subtotal



\### order\_offers

\- id

\- order\_id

\- shop\_id

\- offer\_status

\- response\_deadline

\- responded\_at

\- rejection\_reason



Offer status:

\- pending

\- accepted

\- rejected

\- expired

\- cancelled



\### deliveries

\- id

\- order\_id

\- shop\_id

\- delivery\_status

\- delivery\_person\_name

\- delivery\_person\_phone

\- last\_latitude

\- last\_longitude

\- last\_location\_updated\_at

\- delivered\_at



\### payments

\- id

\- order\_id

\- payment\_provider

\- provider\_reference

\- amount

\- payment\_status

\- created\_at



\## 3. Additional Tables – Later Modules



\- reviews

\- commissions

\- refunds

\- notifications

\- audit\_logs

\- delivery\_location\_history



\## 4. Important Database Rules



\- All primary IDs use UUID.

\- Use foreign keys for relationships.

\- Store monetary values using numeric/decimal types.

\- Store timestamps in UTC.

\- Never trust prices or totals submitted by the mobile application.

\- Validate inventory on the server.

\- Reserve stock atomically.

\- Prevent duplicate order acceptance.

\- Maintain order status history.

\- Protect customer information using Row Level Security.

\- Use server-side functions for privileged operations.



\## 5. Order Lifecycle



CREATED

&#x20; -> PENDING\_RETAILER\_ACCEPTANCE

&#x20; -> ACCEPTED

&#x20; -> PREPARING

&#x20; -> READY\_FOR\_DISPATCH

&#x20; -> OUT\_FOR\_DELIVERY

&#x20; -> DELIVERED

&#x20; -> COMPLETED



Alternative outcomes:

&#x20; -> REJECTED

&#x20; -> EXPIRED

&#x20; -> CANCELLED

&#x20; -> REFUND\_PENDING

&#x20; -> REFUNDED



Only authorised server operations may change

sensitive order states.



\## 6. Inventory Rules



\- Inventory belongs to a specific shop.

\- A product can be listed by multiple shops.

\- Reserved stock cannot be sold again.

\- Stock changes must be atomic.

\- Stock updates must record their timestamp.

\- Orders must preserve the price at purchase time.



\## 7. Security Rules



\- Enable Row Level Security on exposed tables.

\- Customers can access only their permitted records.

\- Shop members can access only their authorised shop data.

\- Admin privileges must be verified server-side.

\- Never expose service-role credentials.

\- Never store raw payment card details.

\- Restrict delivery location access.

\- Log sensitive administrative operations.



