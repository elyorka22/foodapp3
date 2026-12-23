import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsIn,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  Min,
  ValidateIf,
  ValidateNested,
} from 'class-validator';

export class ProductSizeInputDto {
  @ApiProperty({ example: '28 sm' })
  @IsString()
  @MaxLength(40)
  label: string;

  @ApiProperty()
  @IsNumber()
  @Min(0)
  price: number;

  @ApiPropertyOptional({ description: 'Old price. Set only when this size is on promotion.' })
  @IsOptional()
  @ValidateIf((_, value) => value !== null)
  @IsNumber()
  @Min(0)
  comparePrice?: number | null;

  @ApiPropertyOptional({ example: '425 g' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  detail?: string;
}

export const PRODUCT_SALE_UNITS = ['dona', 'gr', 'kg', 'karobka'] as const;
export type ProductSaleUnitValue = (typeof PRODUCT_SALE_UNITS)[number];

export class CreateProductDto {
  @ApiPropertyOptional({ description: 'Preferred merchant UUID' })
  @IsOptional()
  @IsUUID()
  businessId?: string;

  @ApiPropertyOptional({ deprecated: true, description: 'Legacy alias for businessId' })
  @IsOptional()
  @IsUUID()
  restaurantId?: string;

  @ApiPropertyOptional({
    description: 'Branch UUID — omit for shared menu; set for branch-only item',
  })
  @IsOptional()
  @IsUUID()
  branchId?: string;

  @ApiPropertyOptional({ description: 'Global dish category UUID' })
  @IsOptional()
  @IsUUID()
  dishCategoryId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  productCategoryId?: string;

  @ApiPropertyOptional({ deprecated: true, description: 'Alias for dishCategoryId' })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiProperty()
  @IsString()
  name: string;

  @ApiPropertyOptional({
    description:
      'Optional URL slug. Omit or match auto slug from name for unique auto-generation (palov-2, …).',
  })
  @IsOptional()
  @IsString()
  slug?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  description?: string;

  @ApiProperty()
  @IsNumber()
  @Min(0)
  price: number;

  @ApiPropertyOptional()
  @IsOptional()
  @ValidateIf((_, value) => value !== null)
  @IsNumber()
  @Min(0)
  comparePrice?: number | null;

  @ApiPropertyOptional({
    enum: PRODUCT_SALE_UNITS,
    description: 'Sale unit: dona / gr / kg / karobka',
    default: 'dona',
  })
  @IsOptional()
  @IsIn(PRODUCT_SALE_UNITS)
  saleUnit?: ProductSaleUnitValue;

  @ApiPropertyOptional({
    description: 'Pack size in grams when saleUnit is gr: 100, 200, 300, or 500',
    enum: [100, 200, 300, 500],
  })
  @IsOptional()
  @ValidateIf((_, value) => value !== null)
  @Type(() => Number)
  @IsIn([100, 200, 300, 500])
  saleGrams?: number | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isAvailable?: boolean;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  sortOrder?: number;

  @ApiPropertyOptional({
    type: [ProductSizeInputDto],
    description: 'Two or more sizes. Empty list removes sizes. Dish price becomes the lowest size.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(8)
  @ValidateNested({ each: true })
  @Type(() => ProductSizeInputDto)
  sizes?: ProductSizeInputDto[];
}
