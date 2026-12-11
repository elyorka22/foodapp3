-- Old price of a size while a promotion is active.

ALTER TABLE "product_sizes" ADD COLUMN "compare_price" DECIMAL(10,2);
