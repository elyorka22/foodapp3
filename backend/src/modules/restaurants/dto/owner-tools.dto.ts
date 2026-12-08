import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsInt, IsOptional, IsString, Max, MaxLength, Min, MinLength } from 'class-validator';

export class SetPauseDto {
  @ApiProperty({ description: 'Minutes to stay closed. 0 opens the place again.' })
  @IsInt()
  @Min(0)
  @Max(24 * 60)
  minutes: number;
}

export class CreateStaffDto {
  @ApiProperty()
  @IsString()
  @MinLength(2)
  fullName: string;

  @ApiProperty()
  @IsString()
  @MinLength(9)
  phone: string;

  @ApiProperty()
  @IsString()
  @MinLength(6)
  password: string;
}

export class CreateReviewDto {
  @ApiProperty()
  @IsString()
  @MinLength(8)
  trackingToken: string;

  @ApiProperty()
  @IsInt()
  @Min(1)
  @Max(5)
  rating: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  comment?: string;
}

export class ReplyReviewDto {
  @ApiProperty()
  @IsString()
  @MinLength(1)
  @MaxLength(500)
  reply: string;
}
