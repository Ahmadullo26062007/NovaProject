<?php

declare(strict_types=1);

namespace App\Modules\Assistant\Llm;

final readonly class ToolCall
{
    /**
     * @param  array<string, mixed>  $input  arguments chosen by the model — untrusted
     */
    public function __construct(
        public string $id,
        public string $name,
        public array $input,
    ) {}

    /**
     * @return array{id: string, name: string, input: array<string, mixed>}
     */
    public function toArray(): array
    {
        return ['id' => $this->id, 'name' => $this->name, 'input' => $this->input];
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public static function fromArray(array $data): self
    {
        $input = $data['input'] ?? [];

        return new self((string) ($data['id'] ?? ''), (string) ($data['name'] ?? ''), is_array($input) ? $input : []);
    }
}
