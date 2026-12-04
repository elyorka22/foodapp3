import { ApiProperty } from '@nestjs/swagger';
import { IsBoolean } from 'class-validator';

export class SetCityServiceDto {
  @ApiProperty({ description: 'false hides this service in the city' })
  @IsBoolean()
  isEnabled: boolean;
}
