# Garage Ops — Domain Context

**NOT a food truck ordering app.** This is a workflow management tool for a single mechanic.

## Core concepts (rename accordingly)

| Current (foodtruck) | Correct (garage) |
|---|---|
| Order | Service Order / Work Order |
| Order status: draft→open→paid→in_kitchen→ready→completed | Job status: draft→open→in_progress→awaiting_parts→ready_for_pickup→completed |
| POS (point of sale) | Job Intake / New Work Order |
| Cart | Parts & Materials list for a job |
| Kitchen display (KDS) | Workshop Queue / Job Board |
| Kitchen status | Technician status (pending/in_progress/done) |
| Products | Parts (inventory) + Services (labor catalog) |
| Categories | Service categories (engine, brakes, electrical, bodywork, etc.) |
| Menu | Service catalog |
| Payments | Invoicing for services rendered |
| Cash register | End-of-day cash reconciliation |
| Daily report | End-of-day summary (jobs completed, parts used, revenue) |
| Delivery address | Does NOT exist for a garage |
| Delivery | Does NOT exist for a garage |
| Food truck | Oficina mecânica |

## Business model
- Single mechanic, single location
- Customer brings vehicle → mechanic creates work order → lists parts needed → does the work → invoices
- Parts are inventory items (can run out, need reorder tracking)
- Services are labor types with estimated times
- Revenue comes from labor + parts markup
- No delivery, no kitchen, no food

## User roles
- **owner**: Full access, sees everything, manages staff and settings
- **admin**: Can manage orders, parts, customers, reports
- **cashier**: Can create work orders, process payments, manage cash register
- **kitchen** → should be **technician**: Sees workshop queue, updates job status

## What to remove/ignore
- Delivery addresses, delivery fees, delivery flow entirely
- Restaurant:: namespace (already deleted)
- Kitchen display semantics (replace with workshop queue)
- Food truck branding (already fixed)
