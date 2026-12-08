import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { RestaurantsService } from './restaurants.service';
import { RestaurantScheduleService } from './restaurant-schedule.service';
import { CreateRestaurantDto } from './dto/create-restaurant.dto';
import { UpdateRestaurantDto } from './dto/update-restaurant.dto';
import { RestaurantApprovalDto } from './dto/restaurant-approval.dto';
import { AdminRestaurantsQueryDto } from './dto/admin-restaurants-query.dto';
import { SetWorkingHoursDto } from './dto/set-working-hours.dto';
import { SetupOwnerAccountDto } from './dto/setup-owner-account.dto';
import { AddHolidayDto } from './dto/add-holiday.dto';
import { ClearRestaurantTestDataDto } from './dto/clear-restaurant-test-data.dto';
import {
  CreateReviewDto,
  CreateStaffDto,
  ReplyReviewDto,
  SetPauseDto,
} from './dto/owner-tools.dto';
import { PublicRestaurantsQueryDto } from './dto/public-restaurants-query.dto';
import { CreateBranchDto } from './dto/create-branch.dto';
import { UpdateBranchDto } from './dto/update-branch.dto';
import { BusinessBranchesService } from './business-branches.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser, JwtPayload } from '../../common/decorators/current-user.decorator';
import { isUuid } from '../../common/utils/uuid';

/** @deprecated Prefer `/businesses` — kept as compatibility alias. */
@ApiTags('restaurants')
@Controller('restaurants')
export class RestaurantsController {
  constructor(
    private restaurants: RestaurantsService,
    private schedule: RestaurantScheduleService,
    private branches: BusinessBranchesService,
  ) {}

  @Get()
  findAllPublic(@Query() query: PublicRestaurantsQueryDto) {
    return this.restaurants.findAllPublic(query);
  }

  @Get('admin')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  findAllAdmin(@Query() query: AdminRestaurantsQueryDto, @CurrentUser() user: JwtPayload) {
    return this.restaurants.findAllAdmin(query, user);
  }

  @Post('admin/clear-test-data')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  @ApiOperation({
    summary: 'Delete all orders and related test data for selected restaurants (keeps menu & staff)',
  })
  clearTestData(@Body() dto: ClearRestaurantTestDataDto, @CurrentUser() user: JwtPayload) {
    return this.restaurants.clearTestData(dto.businessIds, user);
  }

  @Post('reviews')
  @ApiOperation({ summary: 'Guest review after delivery, matched by tracking token' })
  createReview(@Body() dto: CreateReviewDto) {
    return this.restaurants.createReview(dto);
  }

  @Get(':id/finance')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  getFinance(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.restaurants.getFinance(id, user);
  }

  @Get(':id/availability')
  async getAvailability(@Param('id') id: string) {
    return this.schedule.getAvailability(id);
  }

  @Post(':id/pause')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  setPause(
    @Param('id') id: string,
    @Body() dto: SetPauseDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.setPause(id, dto.minutes, user);
  }

  @Get(':id/earnings')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  listEarnings(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.restaurants.listEarnings(id, user);
  }

  @Get(':id/staff')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  listStaff(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.restaurants.listStaff(id, user);
  }

  @Post(':id/staff')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  addStaff(
    @Param('id') id: string,
    @Body() dto: CreateStaffDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.addStaff(id, dto, user);
  }

  @Delete(':id/staff/:userId')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  removeStaff(
    @Param('id') id: string,
    @Param('userId') userId: string,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.removeStaff(id, userId, user);
  }

  @Get(':id/reviews')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  listReviews(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.restaurants.listReviews(id, user);
  }

  @Post(':id/reviews/:reviewId/reply')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  replyToReview(
    @Param('id') id: string,
    @Param('reviewId') reviewId: string,
    @Body() dto: ReplyReviewDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.replyToReview(id, reviewId, dto.reply, user);
  }

  @Get(':id/working-hours')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  getWorkingHours(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    this.restaurants.assertAccess(id, user);
    return this.schedule.getWorkingHours(id);
  }

  @Post(':id/working-hours')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  setWorkingHours(
    @Param('id') id: string,
    @Body() dto: SetWorkingHoursDto,
    @CurrentUser() user: JwtPayload,
  ) {
    this.restaurants.assertAccess(id, user);
    return this.schedule.setWorkingHours(id, dto.hours);
  }

  @Get(':id/holidays')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  getHolidays(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    this.restaurants.assertAccess(id, user);
    return this.schedule.getHolidays(id);
  }

  @Post(':id/holidays')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  addHoliday(
    @Param('id') id: string,
    @Body() dto: AddHolidayDto,
    @CurrentUser() user: JwtPayload,
  ) {
    this.restaurants.assertAccess(id, user);
    return this.schedule.addHoliday(id, dto.date, dto.reason);
  }

  @Delete(':id/holidays/:holidayId')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  removeHoliday(
    @Param('id') id: string,
    @Param('holidayId') holidayId: string,
    @CurrentUser() user: JwtPayload,
  ) {
    this.restaurants.assertAccess(id, user);
    return this.schedule.removeHoliday(id, holidayId);
  }

  @Get(':param/stats')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  getStats(@Param('param') param: string, @CurrentUser() user: JwtPayload) {
    if (!isUuid(param)) throw new BadRequestException('Invalid restaurant id');
    return this.restaurants.getStats(param, user);
  }

  @Get(':id/branches')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  @ApiOperation({ summary: 'List business branches (multi-city locations)' })
  listBranches(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.branches.list(id, user);
  }

  @Post(':id/branches')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  createBranch(
    @Param('id') id: string,
    @Body() dto: CreateBranchDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.branches.create(id, dto, user);
  }

  @Patch(':id/branches/:branchId')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  updateBranch(
    @Param('id') id: string,
    @Param('branchId') branchId: string,
    @Body() dto: UpdateBranchDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.branches.update(id, branchId, dto, user);
  }

  @Post(':id/branches/:branchId/primary')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  setPrimaryBranch(
    @Param('id') id: string,
    @Param('branchId') branchId: string,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.branches.setPrimary(id, branchId, user);
  }

  @Delete(':id/branches/:branchId')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  deleteBranch(
    @Param('id') id: string,
    @Param('branchId') branchId: string,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.branches.softDelete(id, branchId, user);
  }

  @Get(':param')
  findOne(@Param('param') param: string, @CurrentUser() user?: JwtPayload) {
    if (isUuid(param)) {
      return this.restaurants.findById(param, user);
    }
    return this.restaurants.findBySlug(param);
  }

  @Post()
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  create(@Body() dto: CreateRestaurantDto, @CurrentUser() user: JwtPayload) {
    return this.restaurants.create(dto, user);
  }

  @Patch(':id/approval')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  updateApproval(
    @Param('id') id: string,
    @Body() dto: RestaurantApprovalDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.updateApproval(id, dto.status, dto.note, user);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  update(
    @Param('id') id: string,
    @Body() dto: UpdateRestaurantDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.update(id, dto, user);
  }

  @Post(':id/owner-account')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  setupOwnerAccount(
    @Param('id') id: string,
    @Body() dto: SetupOwnerAccountDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.restaurants.setupOwnerAccount(id, dto, user);
  }

  @Delete(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  remove(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.restaurants.softDelete(id, user);
  }
}
