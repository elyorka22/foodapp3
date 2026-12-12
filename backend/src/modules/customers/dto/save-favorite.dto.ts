import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsUUID } from 'class-validator';

export class SaveFavoriteDto {
  @ApiPropertyOptional({ description: 'Omit to save the whole place' })
  @IsOptional()
  @IsUUID()
  productId?: string;

  @ApiProperty()
  @IsUUID()
  businessId: string;
}
