import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength, MinLength } from 'class-validator';

export class CreateHelpRequestDto {
  @ApiProperty({ example: '+998901234567' })
  @IsString()
  @MinLength(9)
  phone: string;

  @ApiProperty({ example: 'Buyurtma kechikdi' })
  @IsString()
  @MinLength(3)
  @MaxLength(300)
  message: string;
}
