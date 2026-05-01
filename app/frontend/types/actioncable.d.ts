declare module "@rails/actioncable" {
  export interface Subscription {
    unsubscribe(): void
  }

  export interface SubscriptionCollection {
    create(
      channelName: string | Record<string, unknown>,
      mixin?: Record<string, unknown>,
    ): Subscription
  }

  export interface Consumer {
    subscriptions: SubscriptionCollection
  }

  export function createConsumer(url?: string): Consumer
}
