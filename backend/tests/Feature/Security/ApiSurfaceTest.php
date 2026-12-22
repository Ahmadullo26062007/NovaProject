<?php

declare(strict_types=1);

namespace Tests\Feature\Security;

use App\Modules\Identity\Models\User;
use App\Support\Http\Routing\OwnedBinding;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Route;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Symfony\Component\Finder\Finder;
use Tests\Concerns\InteractsWithMoney;
use Tests\TestCase;

/**
 * Whole-API sweeps (OWASP API Top 10, docs/SECURITY_AUDIT.md). New routes and models are covered
 * automatically: adding an unprotected route or an unscoped parameter fails here.
 */
final class ApiSurfaceTest extends TestCase
{
    use InteractsWithMoney, RefreshDatabase;

    /** Routes reachable without a token. */
    private const PUBLIC = [
        'POST api/v1/auth/register',
        'POST api/v1/auth/login',
        'POST api/v1/auth/otp/send',
        'POST api/v1/auth/otp/verify',
        'POST api/v1/auth/password/forgot',
        'POST api/v1/auth/password/reset',
        'GET api/v1/health',
        'GET api/v1/plans',
        'GET api/v1/account/exports/{export}/download', // signed, expiring URL
        'GET api/v1/notes/{noteId}/file/download', // signed, expiring URL (players cannot send a token)
    ];

    /**
     * Parameters resolved in the controller with an explicit user_id scope (reviewed by hand):
     * date — a calendar day; device/export — scoped queries; payment — looked up inside the owned {debt};
     * noteId — only on the signed download URL, whose signature was issued for the owner's note.
     */
    private const SCOPED_BY_HAND = ['date', 'device', 'export', 'payment', 'noteId'];

    /**
     * @return list<Route>
     */
    private function apiRoutes(): array
    {
        return array_values(array_filter(
            iterator_to_array($this->app['router']->getRoutes()),
            fn (Route $r) => str_starts_with($r->uri(), 'api/'),
        ));
    }

    private function key(Route $route): string
    {
        return collect($route->methods())->reject(fn ($m) => $m === 'HEAD')->first().' '.$route->uri();
    }

    public function test_every_route_requires_a_token_except_the_public_list(): void
    {
        $public = [];
        foreach ($this->apiRoutes() as $route) {
            $middleware = $route->gatherMiddleware();
            if (! in_array('auth:sanctum', $middleware, true)) {
                $public[] = $this->key($route);
            }
        }
        sort($public);
        $expected = self::PUBLIC;
        sort($expected);
        $this->assertSame($expected, $public);

        foreach ($this->apiRoutes() as $route) {
            if ($this->key($route) === 'GET api/v1/account/exports/{export}/download') {
                $this->assertContains('signed', $route->gatherMiddleware());
            }
        }
    }

    public function test_public_auth_endpoints_are_rate_limited(): void
    {
        foreach ($this->apiRoutes() as $route) {
            if (in_array($this->key($route), self::PUBLIC, true) && str_contains($route->uri(), '/auth/')) {
                $throttled = collect($route->gatherMiddleware())->contains(fn ($m) => is_string($m) && str_starts_with($m, 'throttle:'));
                $this->assertTrue($throttled, $this->key($route).' has no throttle');
            }
        }
    }

    public function test_every_route_parameter_is_scoped_to_the_owner(): void
    {
        $owned = array_keys(OwnedBinding::registered());
        foreach ($this->apiRoutes() as $route) {
            foreach ($route->parameterNames() as $parameter) {
                $this->assertTrue(
                    in_array($parameter, $owned, true) || in_array($parameter, self::SCOPED_BY_HAND, true),
                    "{$this->key($route)}: {{$parameter}} is neither an OwnedBinding nor reviewed",
                );
            }
        }
    }

    public function test_unknown_or_foreign_ids_give_404_never_500_or_data(): void
    {
        $user = User::factory()->create();
        $checked = 0;
        foreach ($this->apiRoutes() as $route) {
            if ($route->parameterNames() === [] || in_array($this->key($route), self::PUBLIC, true)) {
                continue;
            }
            foreach ([fn () => (string) Str::uuid7(), fn () => 'not-a-uuid'] as $make) {
                $uri = '/'.preg_replace_callback('/\{(\w+)\??\}/', fn ($m) => $m[1] === 'date' ? '2026-01-01' : $make(), $route->uri());
                $method = collect($route->methods())->reject(fn ($m) => $m === 'HEAD')->first();
                $status = $this->json($method, $uri, [], $this->as($user))->getStatusCode();
                // 404: not found; 422: the id is not even well-formed (path constraint or validation).
                $this->assertContains($status, [404, 422], "{$method} {$uri} → {$status}");
                $checked++;
            }
        }
        $this->assertGreaterThan(60, $checked);
    }

    public function test_every_protected_route_rejects_missing_or_bad_tokens(): void
    {
        foreach ($this->apiRoutes() as $route) {
            if (in_array($this->key($route), self::PUBLIC, true)) {
                continue;
            }
            $uri = '/'.preg_replace('/\{(\w+)\??\}/', (string) Str::uuid7(), $route->uri());
            $method = collect($route->methods())->reject(fn ($m) => $m === 'HEAD')->first();
            $this->app['auth']->forgetGuards();
            $this->json($method, $uri)->assertUnauthorized();
            $this->app['auth']->forgetGuards();
            $this->json($method, $uri, [], ['Authorization' => 'Bearer 1|forged-token'])->assertUnauthorized();
        }
    }

    public function test_no_model_lets_clients_assign_the_owner(): void
    {
        $models = 0;
        foreach (Finder::create()->files()->in(app_path('Modules'))->path('Models')->name('*.php') as $file) {
            $class = 'App\\Modules\\'.str_replace(['/', '.php'], ['\\', ''], $file->getRelativePathname());
            if (! class_exists($class) || ! is_subclass_of($class, Model::class) || (new \ReflectionClass($class))->isAbstract()) {
                continue;
            }
            /** @var Model $model */
            $model = new $class;
            if ($model instanceof User || ! Schema::hasColumn($model->getTable(), 'user_id')) {
                continue;
            }
            $this->assertFalse($model->isFillable('user_id'), "{$class}: user_id is mass-assignable");
            $models++;
        }
        $this->assertGreaterThan(15, $models);
    }
}
