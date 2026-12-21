<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Tools;

/**
 * The only tools the model can reach. Anything else (SQL, arbitrary code, other users' data) does not exist for it.
 */
final class ToolRegistry
{
    /** @var array<string, AssistantTool> */
    private array $tools = [];

    /**
     * @param  iterable<AssistantTool>  $tools
     */
    public function __construct(iterable $tools)
    {
        foreach ($tools as $tool) {
            $this->tools[$tool->name()] = $tool;
        }
        ksort($this->tools); // deterministic order keeps the cached prompt prefix stable
    }

    public function find(string $name): ?AssistantTool
    {
        return $this->tools[$name] ?? null;
    }

    public function writeTool(string $name): ?WriteTool
    {
        $tool = $this->find($name);

        return $tool instanceof WriteTool ? $tool : null;
    }

    /**
     * @return list<array{name: string, description: string, schema: array<string, mixed>}>
     */
    public function definitions(): array
    {
        return array_values(array_map(fn (AssistantTool $t) => [
            'name' => $t->name(),
            'description' => $t->description(),
            'schema' => $t->schema(),
        ], $this->tools));
    }

    /**
     * @return list<string>
     */
    public function names(): array
    {
        return array_keys($this->tools);
    }
}
