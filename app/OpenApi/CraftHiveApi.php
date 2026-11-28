<?php

namespace App\OpenApi;

use OpenApi\Spec as OA;

#[OA\OpenApi(version: '3.0.0')]
#[OA\Info(
    title: 'CraftHive API',
    description: 'REST API for the CraftHive community platform. Protected endpoints use the bearer token returned by login or registration.',
    version: '1.0.0',
)]
#[OA\Server(url: '/api', description: 'CraftHive API', fan: OA\Fan::All)]
#[OA\Security\Scheme(
    component: 'bearerAuth',
    type: 'http',
    scheme: 'bearer',
    bearerFormat: 'Opaque token',
    description: 'Use the token returned by POST /auth/login or POST /auth/register.',
)]
#[OA\Schema(
    component: 'User',
    type: 'object',
    properties: [
        new OA\Property(property: 'id', schema: new OA\Schema(type: 'integer')),
        new OA\Property(property: 'name', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'email', schema: new OA\Schema(type: 'string', format: 'email')),
        new OA\Property(property: 'role', schema: new OA\Schema(type: 'string', enum: ['member', 'moderator', 'admin'])),
    ],
)]
#[OA\Schema(
    component: 'Post',
    type: 'object',
    properties: [
        new OA\Property(property: 'id', schema: new OA\Schema(type: 'integer')),
        new OA\Property(property: 'title', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'body', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'topic', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'image_url', schema: new OA\Schema(type: 'string', format: 'uri')),
        new OA\Property(property: 'status', schema: new OA\Schema(type: 'string', enum: ['published', 'hidden'])),
        new OA\Property(property: 'likes_count', schema: new OA\Schema(type: 'integer')),
        new OA\Property(property: 'comments_count', schema: new OA\Schema(type: 'integer')),
        new OA\Property(property: 'liked_by_user', schema: new OA\Schema(type: 'boolean')),
    ],
)]
#[OA\Schema(
    component: 'Category',
    type: 'object',
    properties: [
        new OA\Property(property: 'id', schema: new OA\Schema(type: 'integer')),
        new OA\Property(property: 'name', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'slug', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'description', schema: new OA\Schema(type: 'string')),
    ],
)]
#[OA\Schema(
    component: 'TokenResponse',
    type: 'object',
    properties: [
        new OA\Property(property: 'data', schema: new OA\Schema(ref: '#/components/schemas/User')),
        new OA\Property(property: 'token', schema: new OA\Schema(type: 'string')),
        new OA\Property(property: 'token_type', schema: new OA\Schema(type: 'string', example: 'Bearer')),
        new OA\Property(property: 'expires_at', schema: new OA\Schema(type: 'string', format: 'date-time')),
    ],
)]
#[OA\Schema(
    component: 'UserResponse',
    type: 'object',
    properties: [
        new OA\Property(property: 'data', schema: new OA\Schema(ref: '#/components/schemas/User')),
    ],
)]
#[OA\Schema(
    component: 'PostResponse',
    type: 'object',
    properties: [
        new OA\Property(property: 'data', schema: new OA\Schema(ref: '#/components/schemas/Post')),
    ],
)]
#[OA\Schema(
    component: 'PostCollectionResponse',
    type: 'object',
    properties: [
        new OA\Property(
            property: 'data',
            schema: new OA\Schema(
                type: 'array',
                items: new OA\Schema(ref: '#/components/schemas/Post'),
            ),
        ),
        new OA\Property(property: 'links', schema: new OA\Schema(type: 'object')),
        new OA\Property(property: 'meta', schema: new OA\Schema(type: 'object')),
    ],
)]
#[OA\Schema(
    component: 'CategoryCollectionResponse',
    type: 'object',
    properties: [
        new OA\Property(
            property: 'data',
            schema: new OA\Schema(
                type: 'array',
                items: new OA\Schema(ref: '#/components/schemas/Category'),
            ),
        ),
    ],
)]
#[OA\Operation\Post(
    path: '/auth/register',
    operationId: 'register',
    summary: 'Register a member account',
    tags: ['Authentication'],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['name', 'email', 'password', 'password_confirmation'],
                properties: [
                    new OA\Property(property: 'name', schema: new OA\Schema(type: 'string', maxLength: 255)),
                    new OA\Property(property: 'email', schema: new OA\Schema(type: 'string', format: 'email')),
                    new OA\Property(property: 'password', schema: new OA\Schema(type: 'string', minLength: 8)),
                    new OA\Property(property: 'password_confirmation', schema: new OA\Schema(type: 'string')),
                    new OA\Property(property: 'device_name', schema: new OA\Schema(type: 'string', maxLength: 100)),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(
            response: 201,
            description: 'Account created; includes user data and bearer token.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/TokenResponse')),
        ),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Post(
    path: '/auth/login',
    operationId: 'login',
    summary: 'Log in and create a bearer token',
    tags: ['Authentication'],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['email', 'password'],
                properties: [
                    new OA\Property(property: 'email', schema: new OA\Schema(type: 'string', format: 'email')),
                    new OA\Property(property: 'password', schema: new OA\Schema(type: 'string')),
                    new OA\Property(property: 'device_name', schema: new OA\Schema(type: 'string', maxLength: 100)),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(
            response: 200,
            description: 'Authenticated; includes user data and bearer token.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/TokenResponse')),
        ),
        new OA\Response(response: 401, description: 'Credentials are invalid or the account is inactive.'),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Get(
    path: '/auth/me',
    operationId: 'currentUser',
    summary: 'Get the authenticated user',
    tags: ['Authentication'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(
            response: 200,
            description: 'Current user profile.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/UserResponse')),
        ),
    ],
)]
#[OA\Operation\Delete(
    path: '/auth/logout',
    operationId: 'logout',
    summary: 'Revoke the current bearer token',
    tags: ['Authentication'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Token revoked.')],
)]
#[OA\Operation\Get(
    path: '/categories',
    operationId: 'listCategories',
    summary: 'List categories',
    tags: ['Categories'],
    responses: [
        new OA\Response(
            response: 200,
            description: 'Categories ordered by name.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/CategoryCollectionResponse')),
        ),
    ],
)]
#[OA\Operation\Get(
    path: '/posts',
    operationId: 'listPosts',
    summary: 'Browse published posts',
    description: 'Supports search, category, topic, author, minimum likes, sort, and pagination query parameters.',
    tags: ['Posts'],
    parameters: [
        new OA\Parameter(name: 'search', in: 'query', schema: new OA\Schema(type: 'string')),
        new OA\Parameter(name: 'category_id', in: 'query', schema: new OA\Schema(type: 'integer')),
        new OA\Parameter(name: 'topic', in: 'query', schema: new OA\Schema(type: 'string')),
        new OA\Parameter(name: 'author', in: 'query', schema: new OA\Schema(type: 'string')),
        new OA\Parameter(name: 'min_likes', in: 'query', schema: new OA\Schema(type: 'integer', minimum: 0)),
        new OA\Parameter(name: 'sort', in: 'query', schema: new OA\Schema(type: 'string', enum: ['newest', 'likes', 'trending'])),
        new OA\Parameter(name: 'per_page', in: 'query', schema: new OA\Schema(type: 'integer', minimum: 1, maximum: 50)),
    ],
    responses: [
        new OA\Response(
            response: 200,
            description: 'Paginated published posts.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/PostCollectionResponse')),
        ),
    ],
)]
#[OA\Operation\Get(
    path: '/posts/{post}',
    operationId: 'showPost',
    summary: 'Get a published post',
    tags: ['Posts'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [
        new OA\Security\Requirement(scheme: 'bearerAuth'),
        new OA\Security\Requirement(schemes: []),
    ],
    responses: [
        new OA\Response(
            response: 200,
            description: 'Post details.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/PostResponse')),
        ),
        new OA\Response(response: 404, description: 'Post not found or hidden.'),
    ],
)]
#[OA\Operation\Post(
    path: '/posts',
    operationId: 'createPost',
    summary: 'Create a post',
    tags: ['Posts'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: [
            new OA\MediaType(
                mediaType: 'application/json',
                schema: new OA\Schema(
                    type: 'object',
                    required: ['title', 'body'],
                    properties: [
                        new OA\Property(property: 'title', schema: new OA\Schema(type: 'string', maxLength: 255)),
                        new OA\Property(property: 'body', schema: new OA\Schema(type: 'string', maxLength: 50000)),
                        new OA\Property(property: 'topic', schema: new OA\Schema(type: 'string', maxLength: 100)),
                        new OA\Property(property: 'category_id', schema: new OA\Schema(type: 'integer')),
                    ],
                ),
            ),
            new OA\MediaType(
                mediaType: 'multipart/form-data',
                schema: new OA\Schema(
                    type: 'object',
                    required: ['title', 'body'],
                    properties: [
                        new OA\Property(property: 'title', schema: new OA\Schema(type: 'string', maxLength: 255)),
                        new OA\Property(property: 'body', schema: new OA\Schema(type: 'string', maxLength: 50000)),
                        new OA\Property(property: 'topic', schema: new OA\Schema(type: 'string', maxLength: 100)),
                        new OA\Property(property: 'category_id', schema: new OA\Schema(type: 'integer')),
                        new OA\Property(property: 'image', schema: new OA\Schema(type: 'string', format: 'binary')),
                    ],
                ),
            ),
        ],
    ),
    responses: [
        new OA\Response(
            response: 201,
            description: 'Post created.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/PostResponse')),
        ),
        new OA\Response(response: 401, description: 'Unauthenticated.'),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Put(
    path: '/posts/{post}',
    operationId: 'updatePost',
    summary: 'Update a post',
    tags: ['Posts'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                properties: [
                    new OA\Property(property: 'title', schema: new OA\Schema(type: 'string', maxLength: 255)),
                    new OA\Property(property: 'body', schema: new OA\Schema(type: 'string', maxLength: 50000)),
                    new OA\Property(property: 'topic', schema: new OA\Schema(type: 'string', maxLength: 100)),
                    new OA\Property(property: 'category_id', schema: new OA\Schema(type: 'integer')),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(
            response: 200,
            description: 'Post updated.',
            content: new OA\MediaType(schema: new OA\Schema(ref: '#/components/schemas/PostResponse')),
        ),
        new OA\Response(response: 403, description: 'Not the owner, moderator, or admin.'),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Delete(
    path: '/posts/{post}',
    operationId: 'deletePost',
    summary: 'Delete a post',
    tags: ['Posts'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Post deleted.')],
)]
#[OA\Operation\Put(
    path: '/posts/{post}/like',
    operationId: 'likePost',
    summary: 'Like a post',
    tags: ['Posts'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Like state and updated count.')],
)]
#[OA\Operation\Delete(
    path: '/posts/{post}/like',
    operationId: 'unlikePost',
    summary: 'Remove a like from a post',
    tags: ['Posts'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Like state and updated count.')],
)]
#[OA\Operation\Get(
    path: '/posts/{post}/comments',
    operationId: 'listPostComments',
    summary: 'List visible comments for a post',
    tags: ['Comments'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    responses: [
        new OA\Response(response: 200, description: 'Paginated visible comments.'),
        new OA\Response(response: 404, description: 'Post not found or hidden.'),
    ],
)]
#[OA\Operation\Post(
    path: '/posts/{post}/comments',
    operationId: 'createPostComment',
    summary: 'Comment on a post',
    tags: ['Comments'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['body'],
                properties: [new OA\Property(property: 'body', schema: new OA\Schema(type: 'string', maxLength: 10000))],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 201, description: 'Comment created.'),
        new OA\Response(response: 404, description: 'Post not found or hidden.'),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Delete(
    path: '/comments/{comment}',
    operationId: 'deleteComment',
    summary: 'Delete a comment',
    tags: ['Comments'],
    parameters: [new OA\Parameter\Path(name: 'comment', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(response: 200, description: 'Comment deleted.'),
        new OA\Response(response: 403, description: 'Not the author, moderator, or admin.'),
    ],
)]
#[OA\Operation\Get(
    path: '/users/{user}',
    operationId: 'showUserProfile',
    summary: 'Get a public user profile',
    tags: ['Users'],
    parameters: [new OA\Parameter\Path(name: 'user', schema: new OA\Schema(type: 'integer'))],
    security: [
        new OA\Security\Requirement(scheme: 'bearerAuth'),
        new OA\Security\Requirement(schemes: []),
    ],
    responses: [new OA\Response(response: 200, description: 'Public profile and follow counts.')],
)]
#[OA\Operation\Post(
    path: '/users/{user}/follow',
    operationId: 'followUser',
    summary: 'Follow a user',
    tags: ['Users'],
    parameters: [new OA\Parameter\Path(name: 'user', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(response: 200, description: 'Follow state and follower count.'),
        new OA\Response(response: 422, description: 'Cannot follow your own account.'),
    ],
)]
#[OA\Operation\Delete(
    path: '/users/{user}/follow',
    operationId: 'unfollowUser',
    summary: 'Unfollow a user',
    tags: ['Users'],
    parameters: [new OA\Parameter\Path(name: 'user', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Follow state and follower count.')],
)]
#[OA\Operation\Get(
    path: '/dashboard',
    operationId: 'getDashboard',
    summary: 'Get trending posts and recent reading activity',
    tags: ['Dashboard'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Dashboard data for the current user.')],
)]
#[OA\Operation\Post(
    path: '/posts/{post}/reports',
    operationId: 'reportPost',
    summary: 'Report a post',
    tags: ['Reports'],
    parameters: [new OA\Parameter\Path(name: 'post', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['reason'],
                properties: [
                    new OA\Property(property: 'reason', schema: new OA\Schema(type: 'string', enum: ['spam', 'harassment', 'misinformation', 'inappropriate', 'other'])),
                    new OA\Property(property: 'details', schema: new OA\Schema(type: 'string', maxLength: 2000)),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 201, description: 'Report submitted.'),
        new OA\Response(response: 422, description: 'Cannot report your own content or input is invalid.'),
    ],
)]
#[OA\Operation\Post(
    path: '/comments/{comment}/reports',
    operationId: 'reportComment',
    summary: 'Report a comment',
    tags: ['Reports'],
    parameters: [new OA\Parameter\Path(name: 'comment', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['reason'],
                properties: [
                    new OA\Property(property: 'reason', schema: new OA\Schema(type: 'string', enum: ['spam', 'harassment', 'misinformation', 'inappropriate', 'other'])),
                    new OA\Property(property: 'details', schema: new OA\Schema(type: 'string', maxLength: 2000)),
                ],
            ),
        ),
    ),
    responses: [new OA\Response(response: 201, description: 'Report submitted.')],
)]
#[OA\Operation\Get(
    path: '/moderation/reports',
    operationId: 'listReports',
    summary: 'List reports for moderation',
    tags: ['Moderation'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    parameters: [
        new OA\Parameter(name: 'status', in: 'query', schema: new OA\Schema(type: 'string', enum: ['open', 'resolved', 'rejected'])),
    ],
    responses: [
        new OA\Response(response: 200, description: 'Paginated reports.'),
        new OA\Response(response: 403, description: 'Admin or moderator role required.'),
    ],
)]
#[OA\Operation\Patch(
    path: '/moderation/reports/{report}',
    operationId: 'reviewReport',
    summary: 'Resolve or reject a report',
    tags: ['Moderation'],
    parameters: [new OA\Parameter\Path(name: 'report', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['status'],
                properties: [
                    new OA\Property(property: 'status', schema: new OA\Schema(type: 'string', enum: ['resolved', 'rejected'])),
                    new OA\Property(property: 'resolution_note', schema: new OA\Schema(type: 'string', maxLength: 2000)),
                    new OA\Property(property: 'hide_content', schema: new OA\Schema(type: 'boolean')),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 200, description: 'Report reviewed.'),
        new OA\Response(response: 403, description: 'Admin or moderator role required.'),
        new OA\Response(response: 422, description: 'Validation failed.'),
    ],
)]
#[OA\Operation\Get(
    path: '/admin/users',
    operationId: 'listUsers',
    summary: 'List users for administration',
    tags: ['Administration'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(response: 200, description: 'Paginated users.'),
        new OA\Response(response: 403, description: 'Admin role required.'),
    ],
)]
#[OA\Operation\Patch(
    path: '/admin/users/{user}',
    operationId: 'updateUser',
    summary: 'Update a user role or active status',
    tags: ['Administration'],
    parameters: [new OA\Parameter\Path(name: 'user', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                properties: [
                    new OA\Property(property: 'role', schema: new OA\Schema(type: 'string', enum: ['member', 'moderator', 'admin'])),
                    new OA\Property(property: 'is_active', schema: new OA\Schema(type: 'boolean')),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 200, description: 'User updated.'),
        new OA\Response(response: 403, description: 'Admin role required.'),
        new OA\Response(response: 422, description: 'Invalid update or cannot deactivate/change your own account.'),
    ],
)]
#[OA\Operation\Post(
    path: '/categories',
    operationId: 'createCategory',
    summary: 'Create a category',
    tags: ['Categories'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                required: ['name'],
                properties: [
                    new OA\Property(property: 'name', schema: new OA\Schema(type: 'string', maxLength: 100)),
                    new OA\Property(property: 'description', schema: new OA\Schema(type: 'string', maxLength: 1000)),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 201, description: 'Category created.'),
        new OA\Response(response: 403, description: 'Admin role required.'),
    ],
)]
#[OA\Operation\Put(
    path: '/categories/{category}',
    operationId: 'updateCategory',
    summary: 'Update a category',
    tags: ['Categories'],
    parameters: [new OA\Parameter\Path(name: 'category', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    requestBody: new OA\RequestBody(
        required: true,
        content: new OA\MediaType(
            mediaType: 'application/json',
            schema: new OA\Schema(
                type: 'object',
                properties: [
                    new OA\Property(property: 'name', schema: new OA\Schema(type: 'string', maxLength: 100)),
                    new OA\Property(property: 'description', schema: new OA\Schema(type: 'string', maxLength: 1000)),
                ],
            ),
        ),
    ),
    responses: [
        new OA\Response(response: 200, description: 'Category updated.'),
        new OA\Response(response: 403, description: 'Admin role required.'),
    ],
)]
#[OA\Operation\Delete(
    path: '/categories/{category}',
    operationId: 'deleteCategory',
    summary: 'Delete a category',
    tags: ['Categories'],
    parameters: [new OA\Parameter\Path(name: 'category', schema: new OA\Schema(type: 'integer'))],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(response: 200, description: 'Category deleted.'),
        new OA\Response(response: 403, description: 'Admin role required.'),
    ],
)]
#[OA\Operation\Get(
    path: '/notifications',
    operationId: 'listNotifications',
    summary: 'List notifications for the current user',
    tags: ['Notifications'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'Paginated notifications and unread count.')],
)]
#[OA\Operation\Post(
    path: '/notifications/read-all',
    operationId: 'markAllNotificationsRead',
    summary: 'Mark all notifications as read',
    tags: ['Notifications'],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [new OA\Response(response: 200, description: 'All notifications marked as read.')],
)]
#[OA\Operation\Post(
    path: '/notifications/{notificationId}/read',
    operationId: 'markNotificationRead',
    summary: 'Mark a notification as read',
    tags: ['Notifications'],
    parameters: [
        new OA\Parameter\Path(name: 'notificationId', schema: new OA\Schema(type: 'string', format: 'uuid')),
    ],
    security: [new OA\Security\Requirement(scheme: 'bearerAuth')],
    responses: [
        new OA\Response(response: 200, description: 'Notification marked as read.'),
        new OA\Response(response: 404, description: 'Notification not found for the current user.'),
    ],
)]
class CraftHiveApi {}
