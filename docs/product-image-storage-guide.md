# ShareCart Product Image Storage Guide

## Deferred Implementation TODO

- [ ] Create the public Supabase bucket `sharecart-product-images`.
- [ ] Configure allowed image types and upload size limits.
- [ ] Confirm catalog writes are restricted to trusted backend/admin access.
- [ ] Choose the initial free asset source and record attribution requirements.
- [ ] Curate thumbnails for the most common grocery items.
- [ ] Convert assets to WebP with 256×256 thumbnail and 768×768 full versions.
- [ ] Add image path fields to `CanonicalItem`.
- [ ] Return thumbnail URLs through catalog/list/price response DTOs.
- [ ] Build a reusable Flutter `ProductThumbnail` widget with loading and fallback states.
- [ ] Add images to Add Item suggestions.
- [ ] Add images to Grocery List rows.
- [ ] Add images to Price Insights and History.
- [ ] Keep Home list cards icon-based or use a limited overlapping-thumbnail treatment.
- [ ] Test Supabase public URLs, caching, and AWS migration readiness.

This work is intentionally deferred; no image model, storage, or upload code is required yet.

## Goal

Add product images to catalog items and reuse them across grocery lists, item search, price insights, and price history.

Images should belong to canonical catalog items, not individual shopping-list rows or captured prices.

## Recommended Storage

Use **Supabase Storage** for the initial implementation:

- low operational overhead
- public read URLs for curated product images
- suitable for a small catalog
- easy later migration to AWS S3/CloudFront

Do not store image binary data in PostgreSQL.

## Bucket

Create one public bucket:

```text
sharecart-product-images
```

Public access is appropriate for curated catalog images. Keep future user-uploaded receipts or custom images in a separate private bucket.

## Object Paths

Use stable IDs rather than item names:

```text
canonical-items/{canonicalItemId}/image.webp
canonical-items/{canonicalItemId}/thumbnail.webp
categories/{category}.webp
fallbacks/item-placeholder.webp
```

Using IDs avoids broken links when a product is renamed.

## Database Changes

Add these fields to `canonical_items`:

```sql
image_path VARCHAR(1000)
image_thumbnail_path VARCHAR(1000)
image_updated_at TIMESTAMP
```

Store the object path, not the complete provider URL.

Good:

```text
canonical-items/{id}/thumbnail.webp
```

Storing only the path makes later AWS migration much simpler.

## Backend Contract

Add image values to `CanonicalItemResponse`:

```json
{
  "id": "uuid",
  "name": "Organic Milk",
  "normalizedName": "organic milk",
  "description": "1 gallon",
  "imagePath": "canonical-items/uuid/image.webp",
  "thumbnailPath": "canonical-items/uuid/thumbnail.webp",
  "thumbnailUrl": "https://cdn-host/.../thumbnail.webp"
}
```

Spring Boot should own URL generation through a storage configuration:

```text
app.storage.public-base-url
```

For list and price responses, return or resolve:

- `canonicalItemId`
- `imageThumbnailUrl`

Do not duplicate image URLs in `items` or `item_prices` database tables.

## Flutter Models

Add `imagePath`, `thumbnailPath`, and `thumbnailUrl` to `CanonicalItemModel`.

Add `imageThumbnailUrl` to item/price response models where needed.

## Where Images Should Appear

### Add Item autocomplete

Display a 44×44 thumbnail in each catalog suggestion:

```text
[Image] Organic Milk
        Dairy
```

This is the most important place for confirming that the correct product was selected.

### Grocery List

Display a 44–48px thumbnail next to the item:

```text
[Checkbox] [Image] Organic Milk
                    1 gallon
                    Cheapest at Walmart · $3.49
```

Keep the completion checkbox as the first control.

### Price Insights / Best Prices

Display one thumbnail for each canonical item:

```text
[Image] Organic Milk
        Walmart · $3.49
```

Store ranking should not repeat the large image for every store row.

### Price History

Use a compact 40×40 thumbnail or a category icon fallback.

### Home screen

Do not place a separate product image on every list card. Product images can make Home visually noisy.

Optional future treatment:

- show two or three overlapping item thumbnails
- or use a category/list illustration

## Image Requirements

Use WebP:

- thumbnail: 256×256
- full image: 768×768
- target size: 30–100 KB per image
- square aspect ratio
- rounded-corner presentation handled by Flutter
- transparent or clean light background

Generate thumbnails during upload rather than depending on runtime image transforms during the MVP.

## Flutter Rendering Rules

Use a shared `ProductThumbnail` widget.

Required behavior:

- 40–48px configurable size
- rounded corners
- loading placeholder
- category icon fallback
- generic grocery fallback if the URL fails
- disk and memory cache
- no broken-image icon

Do not use full-size images on list rows.

## Supabase Security

For curated catalog images:

- bucket: public
- read: public
- write: backend/admin only

Never expose the Supabase service-role key to Flutter.

If user uploads are added later:

- use a separate private bucket
- store objects under `{userId}/...`
- use Supabase Storage policies
- serve signed URLs
- validate MIME type and size server-side

## Upload Workflow

1. Prepare WebP full-size and thumbnail versions.
2. Upload under the canonical item ID.
3. Save only the paths in `canonical_items`.
4. Return public thumbnail URLs through Spring Boot.
5. Use cache versioning with `image_updated_at`.

Because curated catalog uploads are infrequent, an admin script or simple internal endpoint is sufficient initially.

## AWS Migration Plan

The migration remains straightforward if database rows store object paths:

1. Create an S3 bucket with the same object paths.
2. Copy Supabase bucket objects to S3.
3. Configure CloudFront.
4. Change `app.storage.public-base-url` in Spring Boot.
5. Keep database records unchanged.
6. Verify image URLs and cache invalidation.

Flutter should not depend directly on Supabase Storage classes or URLs.

## Recommended Implementation Order

1. Add image path fields to `CanonicalItem`.
2. Update catalog DTO/service responses.
3. Add image fields to `CanonicalItemModel`.
4. Build `ProductThumbnail`.
5. Add thumbnails to Add Item suggestions.
6. Add thumbnails to Grocery List rows.
7. Add thumbnails to Price Insights and History.
8. Add an admin upload process.
9. Seed the most common products first.

## Fallback Strategy

Every item without an image should display a category icon:

- Dairy: milk/bottle icon
- Produce: eco icon
- Bakery: bakery icon
- Meat: restaurant icon
- Frozen: AC unit icon
- Household: shopping basket icon
- Unknown: package icon

This allows the app to look complete while the catalog is populated gradually.

## Definition of Done

- Canonical catalog items have stable image paths.
- Flutter displays cached thumbnails with graceful fallbacks.
- Add Item, Grocery List, Price Insights, and History use the same canonical image.
- No duplicate image storage exists for list entries or receipt prices.
- No Supabase service-role credential exists in Flutter.
- Migrating to AWS requires copying files and changing the storage base URL.
