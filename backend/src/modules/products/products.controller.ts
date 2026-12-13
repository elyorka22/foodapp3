import { Body, Controller, Delete, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { BadRequestException } from '@nestjs/common';
import { ProductsService } from './products.service';
import { CreateProductDto } from './dto/create-product.dto';
import { CreateSharedProductDto, UpdateOfferDto } from './dto/create-shared-product.dto';
import { EnrollCatalogDto } from './dto/enroll-catalog.dto';
import { AdminProductsQueryDto } from './dto/admin-products-query.dto';
import { BulkProductsDto } from './dto/bulk-products.dto';
import { ProductImageDto } from './dto/product-image.dto';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { CurrentUser, JwtPayload } from '../../common/decorators/current-user.decorator';

@ApiTags('products')
@Controller('products')
export class ProductsController {
  constructor(private products: ProductsService) {}

  @Get('admin')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  findAllAdmin(@Query() query: AdminProductsQueryDto, @CurrentUser() user: JwtPayload) {
    return this.products.findAllAdmin(query, user);
  }

  @Get('shared')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  listShared(
    @Query('type') type: string | undefined,
    @Query('businessTypeId') businessTypeId: string | undefined,
    @Query('page') page: string | undefined,
    @Query('limit') limit: string | undefined,
    @Query('search') search: string | undefined,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.products.listShared(
      {
        type,
        businessTypeId,
        page: page ? parseInt(page, 10) : undefined,
        limit: limit ? parseInt(limit, 10) : undefined,
        search,
      },
      user,
    );
  }

  @Post('shared')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  createShared(@Body() dto: CreateSharedProductDto, @CurrentUser() user: JwtPayload) {
    return this.products.createShared(dto, user);
  }

  @Patch('shared/:id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  updateShared(
    @Param('id') id: string,
    @Body() dto: Partial<CreateSharedProductDto>,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.products.updateShared(id, dto, user);
  }

  @Delete('shared/:id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER)
  removeShared(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.products.softDeleteShared(id, user);
  }

  @Post('enroll-catalog')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  enrollCatalog(@Body() dto: EnrollCatalogDto, @CurrentUser() user: JwtPayload) {
    return this.products.enrollCatalog(dto, user);
  }

  @Get('offers')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  listOffers(
    @Query('businessId') businessId: string | undefined,
    @Query('restaurantId') restaurantId: string | undefined,
    @CurrentUser() user: JwtPayload,
  ) {
    const id = businessId || restaurantId;
    if (!id) throw new BadRequestException('businessId is required');
    return this.products.listOffers(id, user);
  }

  @Patch('offers/:id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  updateOffer(
    @Param('id') id: string,
    @Body() dto: UpdateOfferDto,
    @CurrentUser() user: JwtPayload,
  ) {
    return this.products.updateOffer(id, dto, user);
  }

  @Post('bulk')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  bulk(@Body() dto: BulkProductsDto, @CurrentUser() user: JwtPayload) {
    return this.products.bulk(dto, user);
  }

  @Get()
  find(
    @Query('restaurantId') restaurantId?: string,
    @Query('businessId') businessId?: string,
    @Query('branchId') branchId?: string,
    @Query('categoryId') categoryId?: string,
    @Query('dishCategoryId') dishCategoryId?: string,
    @Query('categorySlug') categorySlug?: string,
    @Query('search') search?: string,
    @Query('city') city?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const dishSearch = search?.trim();
    if (dishSearch && !dishCategoryId && !categorySlug && !businessId && !restaurantId) {
      return this.products.searchPublicDishes({
        search: dishSearch,
        city,
        page: page ? parseInt(page, 10) : undefined,
        limit: limit ? parseInt(limit, 10) : undefined,
      });
    }
    if (dishCategoryId || categorySlug) {
      return this.products.findByDishCategory({
        dishCategoryId,
        categorySlug,
        city,
        page: page ? parseInt(page, 10) : undefined,
        limit: limit ? parseInt(limit, 10) : undefined,
      });
    }
    const merchantId = businessId || restaurantId;
    if (!merchantId) {
      throw new BadRequestException(
        'businessId (or restaurantId) is required unless dishCategoryId or categorySlug is set',
      );
    }
    return this.products.findByBusiness(merchantId, categoryId, true, branchId);
  }

  @Post()
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  create(@Body() dto: CreateProductDto, @CurrentUser() user: JwtPayload) {
    return this.products.create(dto, user);
  }

  @Post(':id/image')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  addImage(@Param('id') id: string, @Body() dto: ProductImageDto, @CurrentUser() user: JwtPayload) {
    return this.products.addImage(id, dto.url, user);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  update(@Param('id') id: string, @Body() dto: Partial<CreateProductDto>, @CurrentUser() user: JwtPayload) {
    return this.products.update(id, dto, user);
  }

  @Delete(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @ApiBearerAuth()
  @Roles(UserRole.SUPER_ADMIN, UserRole.MANAGER, UserRole.BUSINESS)
  remove(@Param('id') id: string, @CurrentUser() user: JwtPayload) {
    return this.products.softDelete(id, user);
  }
}
