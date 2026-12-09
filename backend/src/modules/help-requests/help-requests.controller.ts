import { Body, Controller, Get, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { UserRole } from '@prisma/client';
import { THROTTLE } from '../../common/constants/throttle.constants';
import { Roles } from '../../common/decorators/roles.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { CreateHelpRequestDto } from './dto/create-help-request.dto';
import { HelpRequestsService } from './help-requests.service';

@ApiTags('help-requests')
@Controller('help-requests')
export class HelpRequestsController {
  constructor(private helpRequests: HelpRequestsService) {}

  @Post()
  @Throttle({ default: THROTTLE.HELP_REQUEST })
  @ApiOperation({ summary: 'Customer leaves a phone so staff can call back' })
  create(@Body() dto: CreateHelpRequestDto) {
    return this.helpRequests.create(dto);
  }

  @Get()
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Help-page phone requests for managers and super admins' })
  list() {
    return this.helpRequests.list();
  }

  @Patch(':id/done')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  @ApiBearerAuth()
  markDone(@Param('id') id: string) {
    return this.helpRequests.markDone(id);
  }
}
