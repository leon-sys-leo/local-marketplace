

\# Local Marketplace – System Architecture



\## 1. Architecture Overview



The platform will use a client-server architecture with a managed backend.



\## 2. Mobile Application



Technology: React Native + Expo + TypeScript.



One shared mobile codebase will initially support two role-based experiences:



\### Buyer

\- Customer registration and login

\- Location permission

\- Product search

\- Nearby shop discovery

\- Price comparison

\- Cart and checkout

\- Order tracking

\- Reviews



\### Retailer

\- Retailer registration

\- Shop profile

\- Inventory management

\- Price and stock updates

\- Order acceptance and rejection

\- Order preparation

\- Delivery status updates

\- Authorised GPS sharing



Access to each experience will be controlled by verified server-side user roles.



\## 3. Backend



Platform: Supabase.



Services:

\- Supabase Authentication

\- PostgreSQL database

\- Row Level Security

\- Supabase Storage

\- Supabase Realtime

\- Supabase Edge Functions



Sensitive business operations must execute on the server.



\## 4. Admin Dashboard



Technology: Next.js + TypeScript.



Responsibilities:

\- Customer management

\- Retailer approval

\- Product catalogue management

\- Inventory monitoring

\- Order monitoring

\- Commission management

\- Dispute management

\- Audit and reporting



\## 5. External Integrations



\- Google Maps Platform for maps and location services

\- Expo Notifications for push notifications

\- Approved payment provider for payment processing

\- SMS/OTP provider if required



All external credentials must be protected.



\## 6. Order Processing



1\. Customer searches for a product.

2\. System identifies matching shop inventory.

3\. Customer selects a shop and places an order request.

4\. Server validates price and stock.

5\. Server reserves stock and creates an order.

6\. Retailer receives an order notification.

7\. Retailer accepts or rejects within the configured response period.

8\. If accepted, order preparation begins.

9\. Retailer updates dispatch status.

10\. Customer receives delivery status and authorised location updates.

11\. Delivery OTP confirms successful handover.

12\. Order is completed and commission is calculated.



\## 7. Security Architecture



\- Server-side role and ownership validation

\- PostgreSQL Row Level Security

\- Secure authentication

\- Protected service credentials

\- Validated server-side order operations

\- Atomic stock reservation

\- Payment verification

\- Restricted location sharing

\- Audit logs

\- Database backups



\## 8. Deployment



\- Mobile: Android application through Expo EAS Build

\- Backend: Supabase managed platform

\- Admin: Next.js hosting platform

\- Source code: Private GitHub repository



\## 9. Architecture Principles



\- One source of truth for inventory and orders

\- No trusted business decisions on the client

\- Secure by default

\- Modular application structure

\- Documented database changes

\- Tested changes before deployment



