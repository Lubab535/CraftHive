<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class SwaggerDocumentationTest extends TestCase
{
    public function test_swagger_documentation_covers_every_api_route(): void
    {
        $this->artisan('l5-swagger:generate')->assertExitCode(0);

        $response = $this->getJson('/docs');

        $response->assertOk()
            ->assertJsonPath('info.title', 'CraftHive API');

        $expectedPaths = [];

        foreach (Route::getRoutes() as $route) {
            if (! str_starts_with($route->uri(), 'api/')
                || str_starts_with((string) $route->getName(), 'l5-swagger.')) {
                continue;
            }

            $path = '/'.substr($route->uri(), 4);

            foreach ($route->methods() as $method) {
                $method = strtolower($method);

                if (in_array($method, ['head', 'options'], true)) {
                    continue;
                }

                $expectedPaths[$path][] = $method;
            }
        }

        foreach ($expectedPaths as &$methods) {
            sort($methods);
        }
        unset($methods);
        ksort($expectedPaths);

        $documentedPaths = $response->json('paths');
        foreach ($documentedPaths as &$operations) {
            $operations = array_keys($operations);
            sort($operations);
        }
        unset($operations);
        ksort($documentedPaths);

        $this->assertSame($expectedPaths, $documentedPaths);

        $this->get('/api/documentation')
            ->assertOk()
            ->assertSeeText('CraftHive API');
    }
}
